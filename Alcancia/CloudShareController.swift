#if DEBUG
  import CloudKit
  import SwiftUI
  import UIKit

  struct CloudShareController: UIViewControllerRepresentable {
    let share: CKShare
    let container: CKContainer
    let onFailure: () -> Void

    func makeUIViewController(context: Context) -> UICloudSharingController {
      let controller = UICloudSharingController(share: share, container: container)
      controller.availablePermissions = [.allowPrivate, .allowReadOnly]
      controller.delegate = context.coordinator
      return controller
    }

    func updateUIViewController(_ controller: UICloudSharingController, context: Context) {}

    func makeCoordinator() -> Coordinator {
      Coordinator(onFailure: onFailure)
    }

    final class Coordinator: NSObject, UICloudSharingControllerDelegate {
      private let onFailure: () -> Void

      init(onFailure: @escaping () -> Void) {
        self.onFailure = onFailure
      }

      func itemTitle(for controller: UICloudSharingController) -> String? {
        "Familia de prueba"
      }

      func cloudSharingController(
        _ controller: UICloudSharingController, failedToSaveShareWithError error: Error
      ) {
        onFailure()
      }
    }
  }
#endif
