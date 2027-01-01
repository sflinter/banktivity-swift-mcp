// Copyright (c) 2026 Steve Flinter. MIT License.

import Foundation

/// The list of accounts in a Banktivity sidebar `Group`, stored in `pItems` as a keyed archive of `IGGCAccountingGroupItem`.
enum SidebarItems {
    static let itemClassName = "IGGCAccountingGroupItem"

    /// The archive without the given account, as Banktivity leaves it after deleting one.
    /// Nil when the archive is not a plain list of items or does not list the account.
    static func removing(_ identifier: String, from data: Data) -> Data? {
        guard let items = items(in: data) else { return nil }
        let kept = items.filter { $0.itemID != identifier }
        return kept.count < items.count ? archive(kept) : nil
    }

    /// The items in order, or nil when the archive holds anything else.
    static func items(in data: Data) -> [ItemArchive]? {
        guard isPlainItemList(data), let unarchiver = try? NSKeyedUnarchiver(forReadingFrom: data) else { return nil }
        unarchiver.requiresSecureCoding = false
        unarchiver.setClass(ItemArchive.self, forClassName: itemClassName)
        let decoded = unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? [Any]
        unarchiver.finishDecoding()
        guard let items = decoded as? [ItemArchive], items.allSatisfy({ $0.itemID != nil && $0.itemType != nil }) else { return nil }
        return items
    }

    static func archive(_ items: [ItemArchive]) -> Data? {
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.setClassName(itemClassName, for: ItemArchive.self)
        archiver.encode(items as NSArray, forKey: NSKeyedArchiveRootObjectKey)
        archiver.finishEncoding()
        // setClassName leaves this library's class in the $classes list, so name Banktivity's there as well.
        guard var plist = try? PropertyListSerialization.propertyList(from: archiver.encodedData, format: nil) as? [String: Any],
              let objects = plist["$objects"] as? [Any] else { return nil }
        plist["$objects"] = objects.map { object -> Any in
            guard var type = object as? [String: Any], type["$classname"] as? String == itemClassName else { return object }
            type["$classes"] = [itemClassName, "NSObject"]
            return type
        }
        return try? PropertyListSerialization.data(fromPropertyList: plist, format: .binary, options: 0)
    }

    /// Only an array of items with an identifier and a type can be written back without losing anything.
    private static func isPlainItemList(_ data: Data) -> Bool {
        guard let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let objects = plist["$objects"] as? [Any] else { return false }
        return objects.allSatisfy { object in
            guard let entry = object as? [String: Any] else { return object is String }
            if let name = entry["$classname"] as? String { return ["NSArray", "NSMutableArray", itemClassName].contains(name) }
            let keys = Set(entry.keys)
            return keys == ["$class", "NS.objects"] || keys == ["$class", "itemID", "itemType"]
        }
    }

    @objc(BanktivityLibSidebarItemArchive)
    final class ItemArchive: NSObject, NSCoding {
        let itemID: String?
        let itemType: String?

        init(itemID: String, itemType: String) {
            self.itemID = itemID
            self.itemType = itemType
        }

        init?(coder: NSCoder) {
            itemID = coder.decodeObject(forKey: "itemID") as? String
            itemType = coder.decodeObject(forKey: "itemType") as? String
        }

        func encode(with coder: NSCoder) {
            coder.encode(itemID, forKey: "itemID")
            coder.encode(itemType, forKey: "itemType")
        }
    }
}
