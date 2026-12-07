import Foundation

enum BatyrGender: String, CaseIterable, Identifiable {
    case male
    case female

    var id: String { rawValue }

    var titleKey: String {
        self == .male ? "genderMale" : "genderFemale"
    }
}
