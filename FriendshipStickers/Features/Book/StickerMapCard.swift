import MapKit
import SwiftUI

/// Small static map of where a sticker was made, the sticker itself as the pin.
/// Tap opens Apple Maps. Hidden when the sticker has no coordinate.
struct StickerMapCard: View {
    let sticker: Sticker
    var height: CGFloat = 96

    var body: some View {
        if let lat = sticker.latitude, let lon = sticker.longitude {
            let coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            Button { openInMaps(coordinate) } label: {
                ZStack(alignment: .bottomLeading) {
                    Map(initialPosition: .region(MKCoordinateRegion(
                        center: coordinate, latitudinalMeters: 450, longitudinalMeters: 450)),
                        interactionModes: []) {
                        Annotation(title, coordinate: coordinate, anchor: .bottom) {
                            pin
                        }
                        .annotationTitles(.hidden)
                    }
                    .allowsHitTesting(false)

                    Label(title, systemImage: "mappin.and.ellipse")
                        .font(Theme.Fonts.caption)
                        .lineLimit(1)
                        .foregroundStyle(Theme.pinkInk)
                        .padding(.horizontal, Theme.Space.s)
                        .padding(.vertical, Theme.Space.xs)
                        .background(Capsule().fill(Theme.pinkMist.opacity(0.92)))
                        .padding(Theme.Space.s)
                }
                .frame(height: height)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                        .stroke(Theme.stickerBorder, lineWidth: 3)
                )
                .shadow(color: Theme.shadow, radius: 6, y: 3)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open \(title) in Maps")
            .accessibilityIdentifier("detail.map")
        }
    }

    private var title: String {
        if let name = sticker.placeName, !name.isEmpty { return name }
        return "Where it was made"
    }

    @ViewBuilder private var pin: some View {
        if let image = sticker.uiImage {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: 40, height: 40)
                .shadow(color: Theme.shadow, radius: 3, y: 2)
        } else {
            Image(systemName: "heart.circle.fill")
                .font(.system(size: 28))
                .foregroundStyle(Theme.pinkDeep, Theme.stickerBorder)
        }
    }

    private func openInMaps(_ coordinate: CLLocationCoordinate2D) {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
        item.name = sticker.placeName ?? sticker.name
        item.openInMaps(launchOptions: [
            MKLaunchOptionsMapCenterKey: NSValue(mkCoordinate: coordinate),
            MKLaunchOptionsMapSpanKey: NSValue(mkCoordinateSpan: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)),
        ])
    }
}
