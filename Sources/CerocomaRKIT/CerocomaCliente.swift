import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public enum CerocomaError: Error, Equatable, Sendable, LocalizedError {
    /// El código postal, INE, provincia o comunidad no existe (HTTP 404).
    case noEncontrado(String)
    /// La API ha rechazado la petición, por ejemplo un texto de búsqueda demasiado corto.
    case api(estado: Int, mensaje: String)
    /// La respuesta no tiene el formato esperado.
    case respuestaInvalida(String)

    public var errorDescription: String? {
        switch self {
        case .noEncontrado(let mensaje): mensaje
        case .api(let estado, let mensaje): "Error \(estado) de la API: \(mensaje)"
        case .respuestaInvalida(let detalle): "Respuesta no válida de la API: \(detalle)"
        }
    }
}

/// Cliente de [api.cerocoma.net](https://api.cerocoma.net): códigos postales, municipios,
/// callejero y festivos de España y Andorra. No necesita API key.
///
/// Los errores de red se propagan como `URLError`; el resto, como `CerocomaError`.
public struct CerocomaCliente: Sendable {
    public typealias Transporte = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    public static let urlPorDefecto = URL(string: "https://api.cerocoma.net/festivos/v1")!

    private let urlBase: URL
    private let transporte: Transporte

    /// - Parameters:
    ///   - urlBase: cámbiala solo si apuntas a un proxy o a otro entorno.
    ///   - transporte: cómo se hacen las peticiones; sustitúyelo en tus tests.
    public init(
        urlBase: URL = CerocomaCliente.urlPorDefecto,
        transporte: @escaping Transporte = { try await URLSession.shared.data(for: $0) }
    ) {
        self.urlBase = urlBase
        self.transporte = transporte
    }

    // MARK: - Búsquedas

    /// Buscador universal: código postal, calle, municipio, código INE, provincia o comunidad.
    public func buscar(_ texto: String) async throws -> Busqueda {
        try await pide(["search"], query: texto)
    }

    /// Municipios cuyo nombre contiene el texto (mínimo 2 caracteres).
    public func buscarMunicipios(_ nombre: String) async throws -> [Municipio] {
        let respuesta: Resultados<Municipio> = try await pide(["buscar"], query: nombre)
        return respuesta.resultados
    }

    /// Calles que coinciden con el texto (mínimo 3 caracteres). La API limita el número de resultados.
    public func buscarCalles(_ nombre: String) async throws -> [Calle] {
        let respuesta: Resultados<Calle> = try await pide(["buscar-calle"], query: nombre)
        return respuesta.resultados
    }

    // MARK: - Códigos postales, municipios y callejero

    /// Municipios de un código postal, con sus festivos locales, regionales y nacionales.
    public func festivos(cp: String) async throws -> [Municipio] {
        let respuesta: MunicipiosDeCp = try await pide(["cp", rellenaCodigo(cp)])
        return respuesta.municipios
    }

    /// Un municipio por su código INE, con sus festivos.
    public func municipio(ine: CodigoINE) async throws -> Municipio {
        try await pide(["ine", ine.valor])
    }

    public func calles(cp: String) async throws -> CallesDeCodigoPostal {
        try await pide(["calles", rellenaCodigo(cp)])
    }

    /// - Parameter codigo: las dos primeras cifras del código postal (`"30"`).
    public func provincia(_ codigo: String) async throws -> Provincia {
        try await pide(["provincia", codigo])
    }

    /// - Parameter codigo: código de la comunidad (`"MUR"`, `"CAT"`…).
    public func comunidad(_ codigo: String) async throws -> ComunidadAutonoma {
        try await pide(["ccaa", codigo])
    }

    // MARK: - Festivos

    /// Festivos locales de todos los municipios en un año. Es una respuesta de varios MB.
    public func festivosLocales(anio: Int) async throws -> [MunicipioAnio] {
        let respuesta: MunicipiosDeAnio = try await pide(["anio", String(anio)])
        return respuesta.municipios
    }

    public func festivosNacionales() async throws -> FestivosPorAnio {
        let respuesta: Nacionales = try await pide(["festivos-nacionales"])
        return respuesta.festivosNacionales
    }

    public func festivosComunidad(_ codigo: String) async throws -> FestivosComunidad {
        try await pide(["festivos-ccaa", codigo])
    }

    public func festivosTodasComunidades() async throws -> FestivosTodasComunidades {
        try await pide(["festivos-ccaa"])
    }

    // MARK: - Datos generales

    public func estadisticas() async throws -> Estadisticas {
        try await pide(["stats"])
    }

    /// Descarga completa de municipios (unos 10 MB): guárdala en lugar de pedirla a menudo.
    public func descargaMunicipios() async throws -> BaseDeMunicipios {
        try await pide(["data", "municipios.json"])
    }

    // MARK: - Petición

    func url(_ ruta: [String], query: String? = nil) -> URL {
        // Cada segmento se escapa entero para que un texto con "/" o "?" no cambie de endpoint.
        let seguros = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        func escapa(_ texto: String) -> String {
            texto.addingPercentEncoding(withAllowedCharacters: seguros) ?? ""
        }

        var componentes = URLComponents(url: urlBase, resolvingAgainstBaseURL: false)!
        var path = componentes.percentEncodedPath
        if path.hasSuffix("/") { path.removeLast() }
        componentes.percentEncodedPath = path + "/" + ruta.map(escapa).joined(separator: "/")

        // `formato=objeto` hace que cada festivo llegue con fecha completa y nombre.
        var parametros = [URLQueryItem(name: "formato", value: "objeto")]
        if let query { parametros.insert(URLQueryItem(name: "q", value: escapa(query)), at: 0) }
        componentes.percentEncodedQueryItems = parametros
        return componentes.url!
    }

    private func pide<T: Decodable>(_ ruta: [String], query: String? = nil) async throws -> T {
        var peticion = URLRequest(url: url(ruta, query: query))
        peticion.setValue("application/json", forHTTPHeaderField: "Accept")

        let (datos, respuesta) = try await transporte(peticion)
        guard let http = respuesta as? HTTPURLResponse else {
            throw CerocomaError.respuestaInvalida("no es una respuesta HTTP")
        }

        let decodificador = JSONDecoder()
        decodificador.keyDecodingStrategy = .convertFromSnakeCase

        guard (200..<300).contains(http.statusCode) else {
            let mensaje = (try? decodificador.decode(RespuestaDeError.self, from: datos))?.error
                ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
            if http.statusCode == 404 { throw CerocomaError.noEncontrado(mensaje) }
            throw CerocomaError.api(estado: http.statusCode, mensaje: mensaje)
        }

        do {
            return try decodificador.decode(T.self, from: datos)
        } catch {
            throw CerocomaError.respuestaInvalida(String(describing: error))
        }
    }
}

// MARK: - Envoltorios de respuesta

private struct RespuestaDeError: Decodable { let error: String }
private struct Resultados<T: Decodable>: Decodable { let resultados: [T] }
private struct MunicipiosDeCp: Decodable { let municipios: [Municipio] }
private struct MunicipiosDeAnio: Decodable { let municipios: [MunicipioAnio] }
private struct Nacionales: Decodable { let festivosNacionales: FestivosPorAnio }
