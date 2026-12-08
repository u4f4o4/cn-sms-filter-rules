//
//  FilterTransferManagerProtocol.swift
//  Simply Filter SMS
//
//  Created by Adi Ben-Dahan on 15/08/2026.
//

import Foundation


enum FilterTransferError: Error, Equatable {
    case invalidFile
    case unsupportedVersion
}

struct FilterExportPayload: Codable, Equatable {
    static let formatIdentifier = "simply-filter-sms-filters"
    static let currentVersion = 2

    let format: String
    let version: Int
    let exportedAt: Date
    let appVersion: String
    let name: String?
    let description: String?
    let author: String?
    let homepage: String?
    let locale: String?
    let filters: [FilterExportRecord]
    let forceClearBeforeImport: [String]?
}

extension FilterExportPayload {
    init(data: Data) throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        do {
            let payload = try decoder.decode(Self.self, from: data)
            guard payload.format == Self.formatIdentifier, payload.version >= 1 else {
                throw FilterTransferError.invalidFile
            }
            guard payload.version <= Self.currentVersion else {
                throw FilterTransferError.unsupportedVersion
            }
            self = payload
        } catch let error as FilterTransferError {
            throw error
        } catch {
            throw FilterTransferError.invalidFile
        }
    }
}

struct FilterExportRecord: Codable, Equatable {
    let text: String?
    let type: String?
    let folder: String?
    let target: String?
    let matching: String?
    let caseSensitivity: String?

    enum CodingKeys: String, CodingKey {
        case text, type, folder, target, matching
        case caseSensitivity = "case"
    }
}

struct FilterTransferCandidate: Equatable, Identifiable {
    let id: UUID
    let text: String
    let type: FilterType
    let denyFolder: MessageFolder
    let filterTarget: FilterTarget
    let filterMatching: FilterMatching
    let filterCase: FilterCase

    init(id: UUID = UUID(),
         text: String,
         type: FilterType,
         denyFolder: MessageFolder,
         filterTarget: FilterTarget,
         filterMatching: FilterMatching,
         filterCase: FilterCase) {
        self.id = id
        self.text = text
        self.type = type
        self.denyFolder = denyFolder
        self.filterTarget = filterTarget
        self.filterMatching = filterMatching
        self.filterCase = filterCase
    }

    init?(record: FilterExportRecord) {
        guard let text = record.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              text.count >= kMinimumFilterLength,
              let type = FilterType(exportKey: record.type),
              type.isTransferable,
              let folder = MessageFolder(exportKey: record.folder, for: type),
              let target = FilterTarget(exportKey: record.target),
              let matching = FilterMatching(exportKey: record.matching),
              let filterCase = FilterCase(exportKey: record.caseSensitivity, for: matching) else {
            return nil
        }

        self.init(text: text,
                  type: type,
                  denyFolder: folder,
                  filterTarget: target,
                  filterMatching: matching,
                  filterCase: filterCase)
    }

    var isImportable: Bool {
        guard self.filterMatching == .regex else { return true }
        return (try? Regex(self.text)) != nil
    }
}
