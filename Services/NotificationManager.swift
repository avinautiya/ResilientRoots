//
//  NotificationManager.swift
//  ResilientRoots
//
//  Created by Avi Nautiyal on 7/13/25.
//
import UserNotifications
import Foundation

class NotificationManager {
    static let shared = NotificationManager()

    func scheduleChecklistReminder(afterSeconds seconds: TimeInterval, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request)
    }

    func sendFloodAlert(title: String, body: String) {
        scheduleChecklistReminder(afterSeconds: 1, title: title, body: body)
    }
}

