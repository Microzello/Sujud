//
//  MessagesViewController.swift
//  SujudMessages
//
//  Sujud in Messages. Sends the next prayer as a link that opens the App
//  Clip, or as a message with the countdown in it, for people who have Sujud.
//  Messages can't do both in one: for people who don't, a message from an app
//  is only a picture, and tapping it leads to the App Store.
//

import Messages
import SwiftUI

final class MessagesViewController: MSMessagesAppViewController {
    private enum Content: Equatable {
        /// The next prayer, to send.
        case compose
        /// A message in the conversation, or about to be sent.
        case message(SharedPrayer)
        /// All the times where a message is from.
        case times(SharedPlace)
    }

    private var content: Content?
    private var contentController: UIViewController?

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        update(for: conversation)
    }

    override func didSelect(_ message: MSMessage, conversation: MSConversation) {
        super.didSelect(message, conversation: conversation)
        update(for: conversation)
    }

    override func didTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        super.didTransition(to: presentationStyle)
        if let activeConversation { update(for: activeConversation) }
    }

    /// In case a message in the conversation is laid out without becoming active.
    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        if presentationStyle == .transcript, let activeConversation { update(for: activeConversation) }
    }

    private func update(for conversation: MSConversation) {
        let selected = conversation.selectedMessage?.url.flatMap(SharedPrayer.init(url:))
        let newContent: Content = switch (presentationStyle, selected) {
        case (.transcript, let prayer?): .message(prayer)
        case (.expanded, let prayer?): .times(prayer.place)
        default: .compose
        }
        guard newContent != content else { return }
        content = newContent
        switch newContent {
        case .compose: show(ComposeView(send: { [weak self] in self?.add($0, as: $1) }))
        case .message(let prayer): show(PrayerMessageView(prayer: prayer))
        case .times(let place): show(NavigationStack { SharedTimesView(place: place) })
        }
    }

    private func show(_ view: some View) {
        contentController?.willMove(toParent: nil)
        contentController?.view.removeFromSuperview()
        contentController?.removeFromParent()
        let controller = UIHostingController(rootView: view)
        controller.view.backgroundColor = .clear
        addChild(controller)
        controller.view.frame = self.view.bounds
        controller.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        self.view.addSubview(controller.view)
        controller.didMove(toParent: self)
        contentController = controller
    }

    /// The size of a message.
    override func contentSizeThatFits(_ size: CGSize) -> CGSize {
        let width = min(size.width, 320)
        return CGSize(width: width, height: (width / PrayerMessageView.aspectRatio).rounded())
    }

    /// Puts it in the text field, ready to send.
    private func add(_ prayer: SharedPrayer, as form: ComposeView.Form) {
        switch form {
        case .link:
            // Sent, the link at the end becomes a card under the text.
            // Inserted by itself it's already a card, but gets lost when sent.
            activeConversation?.insertText("\(prayer.summary)\n\(prayer.place.url.absoluteString)")
        case .countdown:
            activeConversation?.insert(prayer.message)
        }
        requestPresentationStyle(.compact)
    }
}

private extension SharedPrayer {
    /// "Maghrib · 4:50 PM · Toronto"
    var summary: String {
        var time = Date.FormatStyle.dateTime.hour().minute()
        time.timeZone = place.timeZone
        return [event.prayer.localizedName, event.date.formatted(time), place.name].compactMap(\.self).joined(separator: " · ")
    }

    var message: MSMessage {
        // For people without Sujud, and on the Mac.
        let picture = MSMessageTemplateLayout()
        picture.image = PrayerMessageView.picture(of: self)
        picture.caption = place.name ?? String(localized: "Prayer Times")

        let message = MSMessage(session: MSSession())
        message.layout = MSMessageLiveLayout(alternateLayout: picture)
        message.url = url
        message.summaryText = summary
        message.accessibilityLabel = summary
        return message
    }
}
