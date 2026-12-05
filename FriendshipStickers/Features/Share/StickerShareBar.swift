import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Row of share actions under a sticker card: copy, system share sheet, WhatsApp pack.
struct StickerShareBar: View {
    let sticker: Sticker

    @Query(filter: #Predicate<Sticker> { $0.inBook }, sort: \Sticker.createdAt, order: .reverse)
    private var bookStickers: [Sticker]

    @State private var fileURL: URL?
    @State private var toast: String?
    @State private var exporting = false
    @State private var errorMessage: String?
    @State private var copyTick = 0

    var body: some View {
        HStack(spacing: Theme.Space.s) {
            Button(action: copy) { chip("Copy", "doc.on.doc") }
                .buttonStyle(.plain)

            if let fileURL {
                ShareLink(item: fileURL, preview: SharePreview(sticker.name, image: Image(uiImage: sticker.uiImage ?? UIImage()))) {
                    chip("Send", "square.and.arrow.up")
                }
                .buttonStyle(.plain)
            }

            Button(action: exportToWhatsApp) {
                chip(exporting ? "Packing…" : "WhatsApp", exporting ? "hourglass" : "bubble.left.and.bubble.right.fill")
            }
            .buttonStyle(.plain)
            .disabled(exporting)
        }
        .overlay(alignment: .top) {
            if let toast {
                Text(toast)
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.pinkInk)
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.xs)
                    .background(Capsule().fill(Theme.pinkMist))
                    .overlay(Capsule().strokeBorder(Theme.pink, lineWidth: 1.5))
                    .shadow(color: Theme.shadow, radius: 6, y: 3)
                    .fixedSize()
                    .offset(y: -Theme.Space.xxl)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .sensoryFeedback(.success, trigger: copyTick)
        .task(id: sticker.id) { fileURL = await Self.writeShareFile(for: sticker) }
        .alert("WhatsApp", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func chip(_ title: String, _ symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(Theme.Fonts.caption)
            .foregroundStyle(Theme.pinkInk)
            .padding(.horizontal, Theme.Space.m)
            .padding(.vertical, Theme.Space.s)
            .background(Capsule().fill(Theme.pinkSoft))
            .overlay(Capsule().strokeBorder(Theme.pink, lineWidth: 1.5))
    }

    private func copy() {
        guard let data = sticker.imageData else { return }
        UIPasteboard.general.setData(data, forPasteboardType: UTType.png.identifier)
        copyTick += 1
        show("Copied! Paste it in a chat")
    }

    private func exportToWhatsApp() {
        exporting = true
        let images = bookStickers.compactMap(\.uiImage)
        Task {
            defer { exporting = false }
            do {
                try await WhatsAppStickerExporter.export(images: images)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func show(_ message: String) {
        withAnimation(Theme.Motion.press) { toast = message }
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation(Theme.Motion.press) { toast = nil }
        }
    }

    /// Transparent PNG in tmp, named after the sticker, for the share sheet.
    private static func writeShareFile(for sticker: Sticker) async -> URL? {
        guard let data = sticker.imageData else { return nil }
        let safeName = sticker.name.components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }.joined(separator: "-")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(safeName.isEmpty ? "sticker" : safeName)
            .appendingPathExtension("png")
        return await Task.detached {
            (try? data.write(to: url, options: .atomic)) == nil ? nil : url
        }.value
    }
}
