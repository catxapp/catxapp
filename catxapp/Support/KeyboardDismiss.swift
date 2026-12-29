import SwiftUI
import UIKit

enum KeyboardDismiss {
    static func resign() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}

/// Number/decimal pad field. Optional keyboard accessory for sheets; cart uses an in-screen Done instead.
struct PadTextField: UIViewRepresentable {
    enum Keyboard {
        case number
        case decimal

        var uiKeyboardType: UIKeyboardType {
            switch self {
            case .number: .numberPad
            case .decimal: .decimalPad
            }
        }
    }

    @Binding var text: String
    var keyboard: Keyboard = .number
    var placeholder: String = ""
    var textAlignment: NSTextAlignment = .left
    var font: UIFont = .monospacedDigitSystemFont(ofSize: 15, weight: .regular)
    var showsDoneAccessory: Bool = true
    var onEditingChanged: ((Bool) -> Void)? = nil
    var onCommit: (() -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.delegate = context.coordinator
        field.keyboardType = keyboard.uiKeyboardType
        field.placeholder = placeholder
        field.textAlignment = textAlignment
        field.font = font
        field.borderStyle = .none
        field.textColor = .label
        field.tintColor = .systemBlue
        field.adjustsFontForContentSizeCategory = true
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.setContentHuggingPriority(.required, for: .vertical)
        field.setContentCompressionResistancePriority(.required, for: .vertical)
        if showsDoneAccessory {
            field.inputAccessoryView = makeAccessory(coordinator: context.coordinator)
        }
        field.addTarget(context.coordinator, action: #selector(Coordinator.editingChanged(_:)), for: .editingChanged)
        return field
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        context.coordinator.parent = self
        if uiView.text != text {
            uiView.text = text
        }
        uiView.keyboardType = keyboard.uiKeyboardType
        uiView.placeholder = placeholder
        uiView.textAlignment = textAlignment
        uiView.font = font
        if showsDoneAccessory, uiView.inputAccessoryView == nil {
            uiView.inputAccessoryView = makeAccessory(coordinator: context.coordinator)
        } else if !showsDoneAccessory {
            uiView.inputAccessoryView = nil
        }
    }

    private func makeAccessory(coordinator: Coordinator) -> UIToolbar {
        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let flex = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let done = UIBarButtonItem(
            title: "Done",
            style: .done,
            target: coordinator,
            action: #selector(Coordinator.doneTapped)
        )
        toolbar.items = [flex, done]
        return toolbar
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: PadTextField

        init(_ parent: PadTextField) {
            self.parent = parent
        }

        @objc func editingChanged(_ textField: UITextField) {
            parent.text = textField.text ?? ""
        }

        @objc func doneTapped() {
            KeyboardDismiss.resign()
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {
            parent.onEditingChanged?(true)
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            parent.text = textField.text ?? ""
            parent.onEditingChanged?(false)
            parent.onCommit?()
        }
    }
}
