#if DEBUG || FAMILY_ICLOUD
  import CloudKit
  import SwiftUI
  import UIKit

  struct CloudShareController: UIViewControllerRepresentable {
    let share: CKShare
    let container: CKContainer
    var title = "Cofre de Sueños"
    var allowsWriting = false
    let onFailure: () -> Void

    func makeUIViewController(context: Context) -> UICloudSharingController {
      let controller = UICloudSharingController(share: share, container: container)
      controller.availablePermissions = [
        .allowPrivate, allowsWriting ? .allowReadWrite : .allowReadOnly,
      ]
      controller.delegate = context.coordinator
      return controller
    }

    func updateUIViewController(_ controller: UICloudSharingController, context: Context) {}

    func makeCoordinator() -> Coordinator {
      Coordinator(title: title, onFailure: onFailure)
    }

    final class Coordinator: NSObject, UICloudSharingControllerDelegate {
      private let onFailure: () -> Void
      private let title: String

      init(title: String, onFailure: @escaping () -> Void) {
        self.title = title
        self.onFailure = onFailure
      }

      func itemTitle(for controller: UICloudSharingController) -> String? {
        title
      }

      func cloudSharingController(
        _ controller: UICloudSharingController, failedToSaveShareWithError error: Error
      ) {
        onFailure()
      }
    }
  }
#endif
