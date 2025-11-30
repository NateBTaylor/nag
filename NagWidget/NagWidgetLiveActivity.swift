//
//  NagWidgetLiveActivity.swift
//  NagWidget
//
//  Created by Michael Taylor on 11/30/25.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct NagWidgetAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct NagWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NagWidgetAttributes.self) { context in
            // Lock screen/banner UI goes here
            VStack {
                Text("Hello \(context.state.emoji)")
            }
            .activityBackgroundTint(Color.cyan)
            .activitySystemActionForegroundColor(Color.black)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.emoji)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.emoji)")
            } minimal: {
                Text(context.state.emoji)
            }
            .widgetURL(URL(string: "http://www.apple.com"))
            .keylineTint(Color.red)
        }
    }
}

extension NagWidgetAttributes {
    fileprivate static var preview: NagWidgetAttributes {
        NagWidgetAttributes(name: "World")
    }
}

extension NagWidgetAttributes.ContentState {
    fileprivate static var smiley: NagWidgetAttributes.ContentState {
        NagWidgetAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: NagWidgetAttributes.ContentState {
         NagWidgetAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: NagWidgetAttributes.preview) {
   NagWidgetLiveActivity()
} contentStates: {
    NagWidgetAttributes.ContentState.smiley
    NagWidgetAttributes.ContentState.starEyes
}
