import CoreGraphics

// Front-to-back window metadata frozen before presenting the screenshot selection panels.
nonisolated enum ScreenshotWindowTargets {
    struct Surface {
        let id: CGWindowID
        let ownerPID: Int32?
        let layer: Int
        let frame: CGRect
    }

    struct Target {
        let windowID: CGWindowID
        let hitFrame: CGRect
        let captureFrame: CGRect
    }

    @concurrent static func visibleBounds(in image: CGImage, mappedTo frame: CGRect) async -> CGRect? {
        switch image.alphaInfo {
        case .first, .last, .premultipliedFirst, .premultipliedLast, .alphaOnly: break
        default: return nil
        }
        let width = image.width
        let height = image.height
        guard !Task.isCancelled,
              let alpha = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: 0, space: nil, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.alphaOnly.rawValue)),
              let pixels = alpha.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        alpha.setBlendMode(.copy)
        alpha.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        // Count substantially opaque pixels. An isolated speck or thin outer fringe cannot set an edge.
        var columns = [Int](repeating: 0, count: width)
        var rows = [Int](repeating: 0, count: height)
        for y in rows.indices {
            let row = pixels + y * alpha.bytesPerRow
            for x in columns.indices where row[x] >= 128 {
                columns[x] += 1
                rows[y] += 1
            }
        }
        guard let left = columns.firstIndex(where: { $0 > 1 }), let right = columns.lastIndex(where: { $0 > 1 }),
              let top = rows.firstIndex(where: { $0 > 1 }), let bottom = rows.lastIndex(where: { $0 > 1 }),
              left < right, top < bottom,
              rows[top...bottom].reduce(0, +) > (right - left + 1) * (bottom - top + 1) / 2 else { return nil }

        let pointsPerPixelX = frame.width / CGFloat(width)
        let pointsPerPixelY = frame.height / CGFloat(height)
        return CGRect(x: frame.minX + CGFloat(left) * pointsPerPixelX,
                      y: frame.minY + CGFloat(top) * pointsPerPixelY,
                      width: CGFloat(right - left + 1) * pointsPerPixelX,
                      height: CGFloat(bottom - top + 1) * pointsPerPixelY)
    }

    static func grouped(_ surfaces: [Surface]) -> [Target] {
        var roots = Array(surfaces.indices)
        // Work from back to front so a submenu can inherit the main window through its parent menu.
        for index in surfaces.indices.reversed() {
            let surface = surfaces[index]
            guard surface.layer > 0, let owner = surface.ownerPID else { continue }
            if let parent = surfaces.indices.dropFirst(index + 1).first(where: {
                let other = surfaces[$0]
                return other.ownerPID == owner && other.layer >= 0 && other.layer <= surface.layer
                    && surfaces[roots[$0]].layer == 0 && other.frame.intersects(surface.frame)
            }) {
                roots[index] = roots[parent]
            }
        }
        var frames: [Int: CGRect] = [:]
        for index in surfaces.indices {
            let root = roots[index]
            frames[root] = (frames[root] ?? .null).union(surfaces[index].frame)
        }
        return surfaces.indices.map { index in
            let root = roots[index]
            return Target(windowID: surfaces[root].id, hitFrame: surfaces[index].frame,
                          captureFrame: frames[root]!)
        }
    }
}
