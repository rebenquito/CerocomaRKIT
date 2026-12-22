import Foundation
import Testing
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import CerocomaRKIT

private func clienteFalso(estado: Int = 200, _ json: String) -> CerocomaCliente {
    CerocomaCliente { peticion in
        let respuesta = HTTPURLResponse(url: peticion.url!, statusCode: estado, httpVersion: nil, headerFields: nil)!
        return (Data(json.utf8), respuesta)
    }
}

@Suite struct SinRed {
    @Test func construyeURLs() {
        let cliente = CerocomaCliente()
        #expect(cliente.url(["cp", "30001"]).absoluteString
            == "https://api.cerocoma.net/festivos/v1/cp/30001?formato=objeto")
        #expect(cliente.url(["search"], query: "a&b+c d").absoluteString
            == "https://api.cerocoma.net/festivos/v1/search?q=a%26b%2Bc%20d&formato=objeto")
        #expect(cliente.url(["ccaa", "x/../y?z"]).absoluteString
            == "https://api.cerocoma.net/festivos/v1/ccaa/x%2F..%2Fy%3Fz?formato=objeto")
    }

    @Test func rellenaCodigos() {
        #expect(CodigoINE("2063").valor == "02063")
        #expect(CodigoINE("ad100").valor == "AD100")
        #expect(rellenaCodigo(" 3001 ") == "03001")
        #expect(rellenaCodigo("") == "")
    }

    @Test func decodificaMunicipioSinFestivosYCombinaLosTresTipos() async throws {
        let municipio = try await clienteFalso("""
            {"ine":2063,"municipio":"Pozohondo","cod_provincia":"02","festivos":[],
             "festivos_nacionales":{"2026":[{"fecha":"2026-12-25","nombre":"Navidad"}]},
             "festivos_regionales":{"2026":[{"fecha":"2026-04-02","nombre":"Jueves Santo"},
                                            {"fecha":"2026-12-25","nombre":"Repetido"}]},
             "success":true}
            """).municipio(ine: "02063")
        #expect(municipio.ine == "02063")
        #expect(municipio.codProvincia == "02")
        #expect(municipio.festivos?.estaVacio == true)
        #expect(municipio.todosLosFestivos(anio: 2026).map(\.nombre) == ["Jueves Santo", "Navidad"])
    }

    @Test func aceptaCodigoPostalNumerico() async throws {
        let calles = try await clienteFalso(#"{"cp":3001,"total":1,"calles":["MAYOR"]}"#).calles(cp: "03001")
        #expect(calles.cp == "03001")
    }

    @Test func traduceErrores() async {
        let noExiste = clienteFalso(estado: 404, #"{"success":false,"error":"Código postal 99999 no encontrado"}"#)
        await #expect(throws: CerocomaError.noEncontrado("Código postal 99999 no encontrado")) {
            try await noExiste.festivos(cp: "99999")
        }
        let corta = clienteFalso(estado: 400, #"{"success":false,"error":"Muy corta"}"#)
        await #expect(throws: CerocomaError.api(estado: 400, mensaje: "Muy corta")) {
            try await corta.buscarCalles("a")
        }
    }
}

/// Contra la API real: `CEROCOMA_EN_VIVO=1 swift test`.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["CEROCOMA_EN_VIVO"] == "1"), .serialized)
struct EnVivo {
    let cliente = CerocomaCliente()

    @Test func codigoPostalYMunicipio() async throws {
        let municipios = try await cliente.festivos(cp: "30001")
        let murcia = try #require(municipios.first)
        #expect(murcia.municipio == "Murcia")
        #expect(!murcia.todosLosFestivos(anio: 2026).isEmpty)
        #expect(try await cliente.municipio(ine: murcia.ine).cps?.contains("30001") == true)
        #expect(try await cliente.festivos(cp: "AD100").first?.ine == "AD100")
        _ = try await cliente.municipio(ine: "02063")
    }

    @Test(arguments: ["30001", "Murcia", "Gran Via", "Barcelona", "28079", "30", "MUR", "15/09", "zzzzqq"])
    func buscadorUniversal(texto: String) async throws {
        _ = try await cliente.buscar(texto)
    }

    @Test func buscadoresYCallejero() async throws {
        #expect(try await !cliente.buscarMunicipios("Murcia").isEmpty)
        #expect(try await !cliente.buscarCalles("Gran Via").isEmpty)
        #expect(try await cliente.calles(cp: "02142").cp == "02142")
        #expect(try await !cliente.provincia("30").municipios.isEmpty)
        #expect(try await !cliente.comunidad("MUR").municipios.isEmpty)
    }

    @Test func festivosYDatos() async throws {
        #expect(try await !cliente.festivosNacionales()[2026].isEmpty)
        #expect(try await !cliente.festivosComunidad("MUR").festivosRegionales[2026].isEmpty)
        #expect(try await cliente.festivosTodasComunidades().festivosPorCcaa["CAT"] != nil)
        #expect(try await !cliente.festivosLocales(anio: 2026).isEmpty)
        #expect(try await cliente.estadisticas().estadisticas.totalMunicipios > 8000)
        #expect(try await cliente.descargaMunicipios().municipios.count > 8000)
    }

    @Test func errores() async {
        await #expect(throws: CerocomaError.self) { try await cliente.festivos(cp: "99999") }
        await #expect(throws: CerocomaError.self) { try await cliente.buscarCalles("a") }
    }
}
