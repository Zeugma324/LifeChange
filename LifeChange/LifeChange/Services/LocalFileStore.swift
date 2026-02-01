import Foundation
import UIKit

final class LocalFileStore {
    private let fileManager = FileManager.default

    func saveJPEG(_ image: UIImage, prefix: String) -> String? {
        guard let data = image.jpegData(compressionQuality: 0.9) else { return nil }
        let filename = "\(prefix)-\(UUID().uuidString).jpg"
        guard let url = documentsDirectory()?.appendingPathComponent(filename) else { return nil }
        do {
            try data.write(to: url, options: [.atomic])
            return url.path
        } catch {
            return nil
        }
    }

    func loadImage(at path: String) -> UIImage? {
        UIImage(contentsOfFile: path)
    }

    private func documentsDirectory() -> URL? {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
    }
}
