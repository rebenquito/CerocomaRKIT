import Foundation

/// Un municipio. Qué campos llegan rellenos depende del endpoint consultado; el resto son `nil`.
public struct Municipio: Decodable, Hashable, Sendable {
    public let ine: CodigoINE
    public let municipio: String
    public let provincia: String?
    public let codProvincia: String?
    public let ccaa: String?
    public let ccaaNombre: String?
    public let cps: [String]?
    public let lat: Double?
    public let lng: Double?
    public let poblacion: Int?
    /// Festivos locales del municipio.
    public let festivos: FestivosPorAnio?
    public let festivosRegionales: FestivosPorAnio?
    public let festivosNacionales: FestivosPorAnio?
    public let festivosEstado: EstadoFestivos?
    public let tieneFestivos: Bool?

    /// Festivos nacionales, regionales y locales de un año, ordenados y sin fechas repetidas.
    ///
    /// Solo `festivos(cp:)` y `municipio(ine:)` traen los tres tipos.
    public func todosLosFestivos(anio: Int) -> [Festivo] {
        var porFecha: [String: Festivo] = [:]
        for lista in [festivosNacionales, festivosRegionales, festivos] {
            for festivo in lista?[anio] ?? [] where porFecha[festivo.fecha] == nil {
                porFecha[festivo.fecha] = festivo
            }
        }
        return porFecha.values.sorted()
    }
}

/// Una calle del callejero con los datos de su municipio.
public struct Calle: Decodable, Hashable, Sendable {
    public let calle: String
    public let cp: String
    public let ine: CodigoINE
    public let municipio: String
    public let provincia: String?
    public let codProvincia: String?
    public let ccaa: String?
    public let lat: Double?
    public let lng: Double?
    public let poblacion: Int?
    public let festivos: FestivosPorAnio?
    public let festivosEstado: EstadoFestivos?

    private enum CodingKeys: String, CodingKey {
        case calle, cp, ine, municipio, provincia, codProvincia, ccaa, lat, lng, poblacion, festivos, festivosEstado
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        calle = try c.decode(String.self, forKey: .calle)
        cp = try c.decode(CodigoPostalFlexible.self, forKey: .cp).valor
        ine = try c.decode(CodigoINE.self, forKey: .ine)
        municipio = try c.decode(String.self, forKey: .municipio)
        provincia = try c.decodeIfPresent(String.self, forKey: .provincia)
        codProvincia = try c.decodeIfPresent(String.self, forKey: .codProvincia)
        ccaa = try c.decodeIfPresent(String.self, forKey: .ccaa)
        lat = try c.decodeIfPresent(Double.self, forKey: .lat)
        lng = try c.decodeIfPresent(Double.self, forKey: .lng)
        poblacion = try c.decodeIfPresent(Int.self, forKey: .poblacion)
        festivos = try c.decodeIfPresent(FestivosPorAnio.self, forKey: .festivos)
        festivosEstado = try c.decodeIfPresent(EstadoFestivos.self, forKey: .festivosEstado)
    }
}

/// Un resultado del buscador universal. `tipo` indica qué campos esperar.
public struct ResultadoBusqueda: Decodable, Hashable, Sendable {
    /// `"municipio"`, `"calle"`, `"provincia"`, `"ccaa"`…
    public let tipo: String
    public let nombre: String?
    /// Código de la provincia o de la comunidad autónoma.
    public let codigo: String?
    public let calle: String?
    public let cp: String?
    public let cps: [String]?
    public let ine: CodigoINE?
    public let municipio: String?
    public let provincia: String?
    public let ccaa: String?
    public let ccaaNombre: String?
    public let lat: Double?
    public let lng: Double?
    public let poblacion: Int?
    public let festivos: FestivosPorAnio?
    public let festivosEstado: EstadoFestivos?
    public let calles: [String]?
    public let totalCalles: Int?
    public let totalMunicipios: Int?
    public let municipios: [Municipio]?
}

public struct Busqueda: Decodable, Hashable, Sendable {
    public let query: String
    /// Lo que la API ha entendido: `"codigo_postal"`, `"codigo_ine"`, `"provincia"`, `"ccaa"`, `"festivo"`, `"texto"`…
    public let tipoDetectado: String
    public let total: Int
    public let resultados: [ResultadoBusqueda]
}

public struct CallesDeCodigoPostal: Decodable, Hashable, Sendable {
    public let cp: String
    public let total: Int
    public let calles: [String]

    private enum CodingKeys: String, CodingKey { case cp, total, calles }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        cp = try c.decode(CodigoPostalFlexible.self, forKey: .cp).valor
        total = try c.decode(Int.self, forKey: .total)
        calles = try c.decode([String].self, forKey: .calles)
    }
}

/// Municipio con sus festivos locales de un único año.
public struct MunicipioAnio: Decodable, Hashable, Sendable {
    public let ine: CodigoINE
    public let municipio: String
    public let provincia: String
    public let festivos: [Festivo]
    public let festivosEstado: EstadoFestivos?
}

public struct Provincia: Decodable, Hashable, Sendable {
    public let provincia: String
    public let codigo: String
    public let totalMunicipios: Int
    public let municipios: [Municipio]
}

public struct ComunidadAutonoma: Decodable, Hashable, Sendable {
    public let ccaa: String
    public let codigo: String
    public let totalMunicipios: Int
    public let municipios: [Municipio]
}

public struct FestivosComunidad: Decodable, Hashable, Sendable {
    public let ccaa: String
    public let codigo: String
    public let festivosNacionales: FestivosPorAnio
    public let festivosRegionales: FestivosPorAnio
    public let nota: String?
}

public struct FestivosTodasComunidades: Decodable, Hashable, Sendable {
    public struct Comunidad: Decodable, Hashable, Sendable {
        public let nombre: String
        public let festivos: FestivosPorAnio
    }

    public let festivosNacionales: FestivosPorAnio
    /// Indexado por código de comunidad (`"MUR"`, `"CAT"`…).
    public let festivosPorCcaa: [String: Comunidad]
}

public struct Estadisticas: Decodable, Hashable, Sendable {
    public struct Cifras: Decodable, Hashable, Sendable {
        public let totalMunicipios: Int
        public let totalCps: Int
        public let municipiosConFestivos: Int
        public let municipiosConCoords: Int
        public let ccaaConFestivos: [String]
        public let cpsConCalles: Int
        public let totalCalles: Int
    }

    public struct Fuente: Decodable, Hashable, Sendable {
        public let nombre: String
        public let url: String
        public let tipo: String
    }

    public let version: String
    public let actualizacion: String
    public let estadisticas: Cifras
    public let fuentes: [Fuente]
}

/// La descarga completa de municipios.
public struct BaseDeMunicipios: Decodable, Sendable {
    public let version: String
    public let actualizacion: String
    public let licencia: String
    /// Indexado por código INE tal como viene en el fichero.
    public let municipios: [String: Municipio]
}
