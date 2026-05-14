import Foundation
import FirebaseStorage

final class FirebaseImageUploadService {
    
    private let storage = Storage.storage()
    
    func uploadImageData(
        _ data: Data,
        path: String,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        let cleanPath = path.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanPath.isEmpty else {
            completion(.failure(FirebaseImageUploadServiceError.invalidPath))
            return
        }
        
        let ref = storage.reference().child(cleanPath)
        
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        
        ref.putData(data, metadata: metadata) { _, error in
            if let error {
                completion(.failure(error))
                return
            }
            
            ref.downloadURL { url, urlError in
                if let urlError {
                    completion(.failure(urlError))
                    return
                }
                
                guard let urlString = url?.absoluteString else {
                    completion(.failure(FirebaseImageUploadServiceError.downloadURLMissing))
                    return
                }
                
                completion(.success(urlString))
            }
        }
    }
    
    func deleteImageIfExists(
        path: String,
        completion: @escaping () -> Void
    ) {
        let cleanPath = path.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanPath.isEmpty else {
            completion()
            return
        }
        
        storage.reference()
            .child(cleanPath)
            .delete { _ in
                completion()
            }
    }
}

enum FirebaseImageUploadServiceError: LocalizedError {
    case invalidPath
    case downloadURLMissing
    
    var errorDescription: String? {
        switch self {
        case .invalidPath:
            return "Der Storage-Pfad für das Bild ist ungültig."
        case .downloadURLMissing:
            return "Das Bild wurde hochgeladen, aber der Download-Link konnte nicht erstellt werden."
        }
    }
}
