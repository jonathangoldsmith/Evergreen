import SwiftUI

extension View {
    /// Coach links and buddy pairing need uploads (BN2). With them off, the
    /// button asks first; only "Allow and share" turns them on and goes ahead.
    /// That's every upload (`ConsentStep`'s list), so the message says so.
    func uploadConsentAlert(for action: Binding<(() -> Void)?>, model: AppModel) -> some View {
        alert("Sharing needs uploads", isPresented: Binding(
            get: { action.wrappedValue != nil },
            set: { if !$0 { action.wrappedValue = nil } }
        )) {
            Button("Allow and share") {
                model.allowUploadsForSharing()
                action.wrappedValue?()
                action.wrappedValue = nil
            }
            Button("Cancel", role: .cancel) { action.wrappedValue = nil }
        } message: {
            Text("This turns on all uploads, not only what you share. I send your workouts, sleep, heart rate, busy times and answers to Evergreen's server, and analytics to Amplitude. See the list or turn it off in Your data.")
        }
    }
}
