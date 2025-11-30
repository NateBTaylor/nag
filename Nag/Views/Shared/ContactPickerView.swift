//
//  ContactPickerView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI
import ContactsUI

/// A SwiftUI wrapper for CNContactPickerViewController
struct ContactPickerView: UIViewControllerRepresentable {
    
    struct SelectedContact {
        let name: String
        let phoneNumber: String
    }
    
    let onSelect: (SelectedContact) -> Void
    
    func makeUIViewController(context: Context) -> CNContactPickerViewController {
        let picker = CNContactPickerViewController()
        picker.delegate = context.coordinator
        picker.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0")
        picker.predicateForSelectionOfContact = NSPredicate(format: "phoneNumbers.@count == 1")
        picker.predicateForSelectionOfProperty = NSPredicate(format: "key == 'phoneNumbers'")
        return picker
    }
    
    func updateUIViewController(_ uiViewController: CNContactPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(onSelect: onSelect)
    }
    
    class Coordinator: NSObject, CNContactPickerDelegate {
        let onSelect: (SelectedContact) -> Void
        
        init(onSelect: @escaping (SelectedContact) -> Void) {
            self.onSelect = onSelect
        }
        
        func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
            let name = CNContactFormatter.string(from: contact, style: .fullName) ?? "Unknown"
            
            if let phoneNumber = contact.phoneNumbers.first?.value.stringValue {
                onSelect(SelectedContact(name: name, phoneNumber: phoneNumber))
            }
        }
        
        func contactPicker(_ picker: CNContactPickerViewController, didSelect contactProperty: CNContactProperty) {
            let contact = contactProperty.contact
            let name = CNContactFormatter.string(from: contact, style: .fullName) ?? "Unknown"
            
            if let phoneNumber = contactProperty.value as? CNPhoneNumber {
                onSelect(SelectedContact(name: name, phoneNumber: phoneNumber.stringValue))
            }
        }
        
        func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
            // User cancelled
        }
    }
}

// MARK: - Preview Helper

struct ContactPickerPreviewWrapper: View {
    @State private var showPicker = false
    @State private var selectedName = ""
    @State private var selectedPhone = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Selected: \(selectedName)")
            Text("Phone: \(selectedPhone)")
            
            Button("Pick Contact") {
                showPicker = true
            }
        }
        .sheet(isPresented: $showPicker) {
            ContactPickerView { contact in
                selectedName = contact.name
                selectedPhone = contact.phoneNumber
            }
        }
    }
}

#Preview {
    ContactPickerPreviewWrapper()
}
