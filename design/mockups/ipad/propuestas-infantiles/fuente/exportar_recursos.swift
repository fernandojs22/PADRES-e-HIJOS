// Exporta símbolos de SF y recorta el fondo blanco de los avatares de animales.
// Uso (compilar con -O; interpretado tarda minutos):
//   swiftc -O exportar_recursos.swift -o <binario>
//   <binario> <raíz del proyecto> <carpeta de salida>
import AppKit
let root = CommandLine.arguments[1], out = CommandLine.arguments[2]
func save(_ rep: NSBitmapImageRep, _ path: String) { try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path)) }
let names = ["house.fill","star.fill","target","plus","pencil","clock.arrow.circlepath","person.2.fill","cart.fill","banknote.fill","chevron.right","chevron.left","chevron.up.chevron.down","calendar","checkmark","checkmark.circle.fill","checkmark.seal.fill","envelope.fill","bell.fill","icloud.fill","list.bullet","camera.fill","globe","person.badge.plus","flag.fill","rectangle.portrait.and.arrow.right","trash.fill","wifi","battery.100","info.circle.fill","plus.circle.fill","gift.fill","slider.horizontal.3","person.badge.key.fill","arrow.right","arrow.down","tag.fill","sparkles","person.fill"]
for n in names {
  guard let img = NSImage(systemSymbolName: n, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 96, weight: .bold)) else { print("falta", n); continue }
  let s = max(img.size.width, img.size.height) + 4
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 200, pixelsHigh: 200, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  let k = 200 / s, w = img.size.width * k, h = img.size.height * k
  img.draw(in: NSRect(x: (200 - w) / 2, y: (200 - h) / 2, width: w, height: h))
  NSGraphicsContext.restoreGraphicsState(); save(rep, "\(out)/simbolos/\(n).png")
}
let fm = FileManager.default, base = root + "/design/assets/profiles/animales"
for case let f as String in fm.enumerator(atPath: base)! where f.hasSuffix(".jpg") {
  let src = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: base + "/" + f)))!
  let w = src.pixelsWide, h = src.pixelsHigh
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bitmapFormat: .alphaNonpremultiplied, bytesPerRow: w * 4, bitsPerPixel: 32)!
  let s = src.bitmapData!, d = rep.bitmapData!, spp = src.bitsPerPixel / 8, bpr = src.bytesPerRow
  func low(_ i: Int) -> Int { let p = (i / w) * bpr + (i % w) * spp; return Int(min(s[p], s[p+1], s[p+2])) }
  var bg = [Bool](repeating: false, count: w * h), stack: [Int] = []
  for x in 0..<w { stack += [x, (h-1)*w + x] }; for y in 0..<h { stack += [y*w, y*w + w-1] }
  while let i = stack.popLast() { if bg[i] || low(i) < 236 { continue }; bg[i] = true
    let x = i % w, y = i / w
    if x > 0 { stack.append(i-1) }; if x < w-1 { stack.append(i+1) }; if y > 0 { stack.append(i-w) }; if y < h-1 { stack.append(i+w) } }
  for i in 0..<(w*h) { let x = i % w, y = i / w, p = y * bpr + x * spp
    var near = false
    for dy in -2...2 { for dx in -2...2 { let X = x+dx, Y = y+dy; if X >= 0, Y >= 0, X < w, Y < h, bg[Y*w+X] { near = true } } }
    var a = 1.0; if bg[i] { a = 0 } else if near { a = min(1, max(0, Double(255 - low(i)) / 110)) }
    for c in 0..<3 { let v = Double(s[p+c]); d[i*4+c] = a > 0 ? UInt8(max(0, min(255, (v - 255*(1-a)) / a))) : 0 }
    d[i*4+3] = UInt8(a * 255) }
  save(rep, "\(out)/" + ((f as NSString).lastPathComponent as NSString).deletingPathExtension + ".png")
}
