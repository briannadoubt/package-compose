import Foundation

enum PackageNaming {
    static func targetName(from packageName: String) -> String {
        let cleaned = packageName.unicodeScalars.map { scalar -> Character in
            if CharacterSet.alphanumerics.contains(scalar) || scalar == "_" {
                return Character(scalar)
            }
            return "_"
        }

        let value = String(cleaned)
        let trimmed = value.trimmingCharacters(in: CharacterSet(charactersIn: "_"))
        let fallback = trimmed.isEmpty ? "PackageTarget" : trimmed

        if let first = fallback.unicodeScalars.first, CharacterSet.decimalDigits.contains(first) {
            return "Pkg_\(fallback)"
        }

        return fallback
    }

    static func typeName(from targetName: String) -> String {
        let parts = targetName.split(separator: "_").map(String.init).filter { !$0.isEmpty }
        let pascal = parts.map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined()
        return pascal.isEmpty ? "PackageMain" : pascal
    }
}
