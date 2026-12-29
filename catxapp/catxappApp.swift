//
//  catxappApp.swift
//  catxapp
//

import SwiftUI
import UIKit

@main
struct catxappApp: App {
    @State private var appModel = AppModel()
    @State private var isReady = false

    var body: some Scene {
        WindowGroup {
            RootView(isReady: $isReady)
                .environment(appModel)
                .task {
                    await appModel.bootstrap()
                    isReady = true
                }
        }
    }
}

private struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase
    @Binding var isReady: Bool

    var body: some View {
        @Bindable var settings = app.settings

        ZStack {
            MainTabView()
                .opacity(isReady ? 1 : 0)

            if isReady, !settings.hasCompletedOnboarding {
                OnboardingView(
                    onFinish: {
                        settings.hasCompletedOnboarding = true
                    },
                    onStartTrial: {
                        app.presentPaywall(focus: .pro)
                    }
                )
                .transition(.opacity)
            }

            if !isReady {
                LaunchSplashView()
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: isReady)
        .preferredColorScheme(settings.appearance.colorScheme)
        .animation(.easeInOut(duration: 0.2), value: settings.appearance)
        .environment(\.locale, settings.language.locale)
        .id(settings.language)
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, isReady else { return }
            Task {
                await app.freeLookups.resolveLimit()
                await app.subscription.refreshEntitlements()
                await app.refreshLiveMarket()
                displayStoreMessageIfClear()
            }
        }
        .onChange(of: storeMessageBlocked) { _, blocked in
            guard !blocked else { return }
            displayStoreMessageIfClear()
        }
        .onChange(of: isReady) { _, ready in
            guard ready else { return }
            displayStoreMessageIfClear()
        }
        .onChange(of: app.subscription.pendingStoreMessage != nil) { _, _ in
            displayStoreMessageIfClear()
        }
    }

    /// Hold Apple's win-back and billing sheets until launch, onboarding, and checkout screens are done.
    private var storeMessageBlocked: Bool {
        !isReady
            || !app.settings.hasCompletedOnboarding
            || app.showPaywall
            || app.showProExitFeedback
            || app.showSaveCartSheet
            || app.addToCartConverter != nil
            || app.invoiceSheetPresented
    }

    private func displayStoreMessageIfClear() {
        guard !storeMessageBlocked else { return }
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })
        else { return }
        app.subscription.displayPendingStoreMessage(in: scene)
    }
}
