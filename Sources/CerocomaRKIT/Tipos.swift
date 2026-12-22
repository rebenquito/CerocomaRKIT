import Foundation

/// Código INE de un municipio, siempre como texto de 5 caracteres (`"02063"`).
/// La API lo envía como número en España (`2063`) y como texto en Andorra (`"AD100"`).
public struct CodigoINE: Codable, Hashable, Sendable, CustomStringConvertible, ExpressibleByStringLiteral {
    public let valor: String

    public init(_ valor: String) {
        self.valor = rellenaCodigo(valor)
    }

    public init(stringLiteral valor: String) {
        self.init(valor)
    }

    public init(from decoder: any Decoder) throws {
        self.init(try decodificaTextoONumero(decoder))
    }

    public func encode(to encoder: any Encoder) throws {
        var contenedor = encoder.singleValueContainer()
        try contenedor.encode(valor)
    }

    public var description: String { valor }
}

/// Un festivo con su fecha completa.
public struct Festivo: Codable, Hashable, Sendable, Comparable {
    /// Fecha en formato `AAAA-MM-DD`.
    public let fecha: String
    public let nombre: String

    public init(fecha: String, nombre: String) {
        self.fecha = fecha
        self.nombre = nombre
    }

    /// Año, mes y día, para construir una `Date` con el calendario y zona horaria que uses.
    public var componentes: DateComponents? {
        let partes = fecha.split(separator: "-").compactMap { Int($0) }
        guard partes.count == 3 else { return nil }
        return DateComponents(year: partes[0], month: partes[1], day: partes[2])
    }

    public static func < (a: Festivo, b: Festivo) -> Bool { a.fecha < b.fecha }
}

/// Festivos agrupados por año: `municipio.festivos?[2026]`.
public struct FestivosPorAnio: Codable, Hashable, Sendable {
    public let porAnio: [Int: [Festivo]]

    public init(_ porAnio: [Int: [Festivo]]) {
        self.porAnio = porAnio
    }

    public init(from decoder: any Decoder) throws {
        // Cuando no hay festivos la API responde `[]` en lugar de `{}`.
        if let vacio = try? decoder.unkeyedContainer(), vacio.count == 0 {
            porAnio = [:]
            return
        }
        porAnio = try [Int: [Festivo]](from: decoder)
    }

    public func encode(to encoder: any Encoder) throws {
        try porAnio.encode(to: encoder)
    }

    public subscript(anio: Int) -> [Festivo] { porAnio[anio] ?? [] }

    public var anios: [Int] { porAnio.keys.sorted() }
    public var estaVacio: Bool { porAnio.values.allSatisfy(\.isEmpty) }
}

/// Aviso de la API sobre lo completos que están los festivos locales de un municipio.
public struct EstadoFestivos: Codable, Hashable, Sendable {
    public let anio: Int
    public let n: Int
    /// Por ejemplo `"faltan"`.
    public let estado: String
    public let aviso: String?
}

/// Los códigos numéricos (postales o INE) tienen 5 cifras; la API a veces pierde los ceros iniciales.
func rellenaCodigo(_ codigo: String) -> String {
    let limpio = codigo.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    guard !limpio.isEmpty, limpio.count < 5, limpio.allSatisfy(\.isNumber) else { return limpio }
    return String(repeating: "0", count: 5 - limpio.count) + limpio
}

func decodificaTextoONumero(_ decoder: any Decoder) throws -> String {
    let contenedor = try decoder.singleValueContainer()
    if let numero = try? contenedor.decode(Int.self) { return String(numero) }
    return try contenedor.decode(String.self)
}

/// Código postal que puede llegar como texto o como número.
struct CodigoPostalFlexible: Decodable {
    let valor: String

    init(from decoder: any Decoder) throws {
        valor = rellenaCodigo(try decodificaTextoONumero(decoder))
    }
}
