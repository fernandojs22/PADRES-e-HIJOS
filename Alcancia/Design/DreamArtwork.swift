import Foundation
import SwiftUI

/// Relaciona nombres de metas y conceptos con un dibujo. No guarda información.
enum DreamArtwork {
  static let goalOptions = ["🎮", "🔭", "🚲", "📚", "🧸", "⚽️", "🎨", "🎁"]
  static let skates = "🛼"

  private static let keywords: [(symbol: String, words: [String])] = [
    (skates, ["patin", "skate"]),
    ("🚲", ["bici", "bike", "bicycle"]),
    ("🎂", ["cumple", "birthday", "bizcocho", "cake"]),
    ("🏖️", ["playa", "beach", "vacacion", "vacation"]),
    ("✈️", ["viaje", "trip", "travel", "avion", "vuelo"]),
    ("🦕", ["dinosaur"]),
    ("🔭", ["telescop", "espacio", "space"]),
    ("📚", ["libro", "book", "cuento", "cuaderno", "escuela", "school", "utiles"]),
    ("🎮", ["juego", "videojuego", "game", "consola", "nintendo", "playstation", "xbox", "roblox"]),
    ("⚽️", ["pelota", "balon", "futbol", "ball", "soccer"]),
    ("🎨", ["pintura", "pintar", "colores", "dibuj", "paint", "crayon"]),
    ("🧸", ["juguete", "peluche", "muneca", "muneco", "toy", "doll", "lego"]),
    ("🚗", ["carro", "carrito", "car", "cars", "auto"]),
    ("📱", ["telefono", "celular", "phone", "iphone", "tablet", "ipad"]),
    ("👟", ["zapato", "tenis", "shoe", "sneaker"]),
    ("👕", ["ropa", "camisa", "camiseta", "pantalon", "clothes", "shirt"]),
    ("🍦", ["helado", "ice"]),
    ("🍕", ["pizza"]),
    ("🍿", ["cine", "pelicula", "movie"]),
    ("🍬", ["dulce", "caramelo", "chocolate", "candy"]),
    ("🧃", ["jugo", "merienda", "juice", "snack", "refresco"]),
    ("🍽️", ["comida", "almuerzo", "cena", "food", "lunch", "dinner"]),
    ("🐶", ["perro", "mascota", "gato", "pet", "dog", "cat"]),
    ("🎸", ["guitarra", "musica", "music", "guitar"]),
    ("🏆", ["premio", "logro", "prize", "award"]),
    ("🎁", ["regalo", "gift", "present"]),
    ("💵", ["mesada", "allowance", "semanal"]),
    ("🏡", ["familia", "familiar", "family", "casa", "home"]),
    ("💰", ["moneda", "monedas", "coin", "coins"]),
    ("🐷", ["saldo", "inicial"]),
  ]

  static let goalSymbols = Set(goalOptions + keywords.map(\.symbol) + ["⭐️"])

  /// Devuelve el dibujo solo si pertenece a la lista de la app.
  static func validatedGoalSymbol(_ symbol: String?) -> String? {
    symbol.flatMap { goalSymbols.contains($0) ? $0 : nil }
  }

  static func suggestedSymbol(for text: String) -> String? {
    let words = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
      .lowercased().split { !$0.isLetter }
    return keywords.first { entry in
      entry.words.contains { keyword in
        words.contains { $0 == keyword || (keyword.count > 3 && $0.hasPrefix(keyword)) }
      }
    }?.symbol
  }

  static func goalSymbol(name: String, chosen: String?) -> String {
    validatedGoalSymbol(chosen) ?? suggestedSymbol(for: name) ?? "⭐️"
  }

  /// Opciones para elegir; incluye primero la sugerida por el nombre.
  static func goalOptions(for name: String, chosen: String?) -> [String] {
    var options = goalOptions
    let extra = validatedGoalSymbol(chosen) ?? suggestedSymbol(for: name)
    if let extra, !options.contains(extra) {
      options.removeLast()
      options.insert(extra, at: 0)
    }
    return options
  }

  static func movementSymbol(concept: String, credit: Bool, correction: Bool = false) -> String {
    if correction { return "↩️" }
    let completed = "Meta completada: "
    if concept.hasPrefix(completed) {
      return suggestedSymbol(for: String(concept.dropFirst(completed.count))) ?? "🏆"
    }
    return suggestedSymbol(for: concept) ?? (credit ? "💰" : "🛒")
  }

  static func bankSymbol(_ systemImage: String?) -> String {
    switch systemImage {
    case "heart.fill": "❤️"
    case "gift.fill": "🎁"
    case "star.fill": "⭐️"
    default: "🏖️"
    }
  }

  static func name(for symbol: String) -> LocalizedStringKey {
    switch symbol {
    case skates: "Patines"
    case "🎮": "Videojuego"
    case "🔭": "Telescopio"
    case "🚲": "Bicicleta"
    case "📚": "Libros"
    case "🧸": "Juguete"
    case "⚽️": "Pelota"
    case "🎨": "Pinturas"
    case "🎁": "Regalo"
    default: LocalizedStringKey(symbol)
    }
  }

  static func goalBackground(_ symbol: String) -> Color {
    switch symbol {
    case skates, "⭐️", "💰", "🏆": Palette.sun
    case "🚲", "🧸", "🎁", "🎂": Color(light: 0xFFD8E3, dark: 0x643A55)
    case "🏖️", "✈️", "⚽️": Color(light: 0xBFEFF3, dark: 0x1F5560)
    case "🎨", "🔭": Palette.lilac
    default: Color(light: 0xD5F6E3, dark: 0x1D5540)
    }
  }
}

/// Dibujo de una meta o de un concepto, sin fondo.
struct DreamPicture: View {
  @Environment(\.colorScheme) private var colorScheme
  let symbol: String
  let size: CGFloat

  var body: some View {
    Group {
      if symbol == DreamArtwork.skates {
        Image("Skate").resizable().scaledToFit()
      } else {
        // Un emoji conserva su tamaño: es una ilustración, no texto para leer.
        Text(verbatim: symbol).font(.system(size: size * 0.82)).fixedSize()
      }
    }
    .frame(width: size, height: size)
    // De noche, un borde claro separa del fondo los dibujos oscuros.
    .shadow(color: .white.opacity(colorScheme == .dark ? 0.9 : 0), radius: 1)
    .shadow(color: .white.opacity(colorScheme == .dark ? 0.35 : 0), radius: 2)
    .accessibilityHidden(true)
  }
}

struct DreamPictureTile: View {
  let symbol: String
  let size: CGFloat
  var background: Color?

  var body: some View {
    DreamPicture(symbol: symbol, size: size * (symbol == DreamArtwork.skates ? 0.95 : 0.7))
      .frame(width: size, height: size)
      .background(
        background ?? DreamArtwork.goalBackground(symbol),
        in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
      .accessibilityHidden(true)
  }
}
