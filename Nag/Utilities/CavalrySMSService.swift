//
//  CavalrySMSService.swift
//  Nag
//
//  Created by Michael Taylor on 11/30/25.
//


//
//  CavalrySMSService.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import Foundation

/// Service for sending Cavalry SMS alerts via backend API
actor CavalrySMSService {
    
    // MARK: - Singleton
    static let shared = CavalrySMSService()
    
    // MARK: - Configuration
    // TODO: Move these to a secure configuration (e.g., Config.plist, CloudKit, or keychain)
    private let apiURL = "https://nag-cavalry-sms.YOUR_SUBDOMAIN.workers.dev"  // Replace with your worker URL
    private let apiKey = "YOUR_API_SECRET_KEY"  // Replace with your API secret key
    
    private init() {}
    
    // MARK: - Types
    
    struct SMSRequest: Encodable {
        let to: String
        let message: String
        let userId: String?
    }
    
    struct SMSResponse: Decodable {
        let success: Bool?
        let messageId: String?
        let status: String?
        let error: String?
        let details: String?
    }
    
    enum SMSError: Error, LocalizedError {
        case invalidPhoneNumber
        case networkError(Error)
        case serverError(String)
        case unauthorized
        case rateLimited
        case unknown
        
        var errorDescription: String? {
            switch self {
            case .invalidPhoneNumber:
                return "Invalid phone number format"
            case .networkError(let error):
                return "Network error: \(error.localizedDescription)"
            case .serverError(let message):
                return "Server error: \(message)"
            case .unauthorized:
                return "Unauthorized request"
            case .rateLimited:
                return "Too many requests. Please try again later."
            case .unknown:
                return "An unknown error occurred"
            }
        }
    }
    
    // MARK: - Public API
    
    /// Send an SMS to the specified phone number
    /// - Parameters:
    ///   - phoneNumber: Phone number in E.164 format (e.g., +15551234567)
    ///   - message: Message body to send
    ///   - userId: Optional user ID for rate limiting
    /// - Returns: Message ID from Twilio on success
    func sendSMS(to phoneNumber: String, message: String, userId: String? = nil) async throws -> String {
        // Validate phone number format
        let cleanedNumber = cleanPhoneNumber(phoneNumber)
        guard isValidE164(cleanedNumber) else {
            throw SMSError.invalidPhoneNumber
        }
        
        // Build request
        guard let url = URL(string: apiURL) else {
            throw SMSError.unknown
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 30
        
        let body = SMSRequest(to: cleanedNumber, message: message, userId: userId)
        request.httpBody = try JSONEncoder().encode(body)
        
        // Send request
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw SMSError.networkError(error)
        }
        
        // Handle response
        guard let httpResponse = response as? HTTPURLResponse else {
            throw SMSError.unknown
        }
        
        let smsResponse = try? JSONDecoder().decode(SMSResponse.self, from: data)
        
        switch httpResponse.statusCode {
        case 200:
            if let messageId = smsResponse?.messageId {
                return messageId
            }
            throw SMSError.unknown
            
        case 401:
            throw SMSError.unauthorized
            
        case 429:
            throw SMSError.rateLimited
            
        case 400...499:
            throw SMSError.serverError(smsResponse?.error ?? "Client error")
            
        case 500...599:
            throw SMSError.serverError(smsResponse?.details ?? smsResponse?.error ?? "Server error")
            
        default:
            throw SMSError.unknown
        }
    }
    
    // MARK: - Phone Number Helpers
    
    /// Clean and format phone number to E.164
    private func cleanPhoneNumber(_ number: String) -> String {
        // Remove all non-digit characters except leading +
        var cleaned = number.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let hasPlus = cleaned.hasPrefix("+")
        cleaned = cleaned.filter { $0.isNumber }
        
        // Add + back if it was there, or add +1 for US numbers without country code
        if hasPlus {
            return "+" + cleaned
        } else if cleaned.count == 10 {
            // Assume US number
            return "+1" + cleaned
        } else if cleaned.count == 11 && cleaned.hasPrefix("1") {
            return "+" + cleaned
        }
        
        return "+" + cleaned
    }
    
    /// Validate E.164 phone number format
    private func isValidE164(_ number: String) -> Bool {
        let regex = #"^\+[1-9]\d{1,14}$"#
        return number.range(of: regex, options: .regularExpression) != nil
    }
}

// MARK: - Convenience Extension for BuddyMessageManager

extension CavalrySMSService {
    
    /// Send cavalry alert for a reminder
    /// - Parameters:
    ///   - reminder: The reminder that triggered cavalry
    ///   - buddy: The accountability buddy to notify
    ///   - userName: The user's name for the message
    /// - Returns: Message ID on success
    func sendCavalryAlert(
        for reminder: Reminder,
        to buddy: AccountabilityBuddy,
        userName: String
    ) async throws -> String {
        let message = formatCavalryMessage(
            template: reminder.customBuddyMessage ?? buddy.defaultMessage,
            taskTitle: reminder.title,
            userName: userName.isEmpty ? "Your friend" : userName
        )
        
        return try await sendSMS(
            to: buddy.phoneNumber,
            message: message,
            userId: reminder.id.uuidString
        )
    }
    
    private func formatCavalryMessage(template: String, taskTitle: String, userName: String) -> String {
        return template
            .replacingOccurrences(of: "{TASK}", with: taskTitle)
            .replacingOccurrences(of: "{USER}", with: userName)
            .replacingOccurrences(of: "{TIME}", with: Date().formatted(date: .omitted, time: .shortened))
    }
}