# CerocomaRKIT

Cliente Swift de [api.cerocoma.net](https://api.cerocoma.net): códigos postales, municipios, callejero y festivos
(nacionales, regionales y locales) de España y Andorra. Sin API key y sin dependencias.

iOS 15+, macOS 12+, tvOS 15+, watchOS 8+ y Swift 6 (también sirve en backends Vapor).

## Instalación

En `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/rebenquito/CerocomaRKIT.git", from: "1.0.0"),
],
targets: [
    .target(name: "MiApp", dependencies: [
        .product(name: "CerocomaRKIT", package: "CerocomaRKIT"),
    ]),
]
```

En Xcode: **File → Add Package Dependencies…** y pega `https://github.com/rebenquito/CerocomaRKIT.git`.

## Uso

```swift
import CerocomaRKIT

let cerocoma = CerocomaCliente()

// Código postal → municipios con sus festivos
let municipios = try await cerocoma.festivos(cp: "30001")
for municipio in municipios {
    print(municipio.municipio, municipio.provincia ?? "")
    for festivo in municipio.todosLosFestivos(anio: 2026) {
        print(festivo.fecha, festivo.nombre)
    }
}

// Errores
do {
    _ = try await cerocoma.festivos(cp: "99999")
} catch CerocomaError.noEncontrado(let mensaje) {
    print(mensaje)
}
```

## Métodos

| Método | Endpoint |
|---|---|
| `buscar(_:)` | `/search?q=` |
| `buscarMunicipios(_:)` | `/buscar?q=` |
| `buscarCalles(_:)` | `/buscar-calle?q=` |
| `festivos(cp:)` | `/cp/{cp}` |
| `municipio(ine:)` | `/ine/{ine}` |
| `calles(cp:)` | `/calles/{cp}` |
| `provincia(_:)` | `/provincia/{cod}` |
| `comunidad(_:)` | `/ccaa/{cod}` |
| `festivosLocales(anio:)` | `/anio/{año}` |
| `festivosNacionales()` | `/festivos-nacionales` |
| `festivosComunidad(_:)` | `/festivos-ccaa/{cod}` |
| `festivosTodasComunidades()` | `/festivos-ccaa` |
| `estadisticas()` | `/stats` |
| `descargaMunicipios()` | `/data/municipios.json` |

## A tener en cuenta

- Los festivos **locales de 2027-2030 son proyecciones estimadas** por la propia API.
- Si `municipio.festivosEstado` no es `nil`, lee su `aviso`: pueden faltar festivos locales.
- Los códigos INE y postales se devuelven siempre como texto de 5 caracteres (`"02063"`).
- El paquete no guarda caché; `festivosLocales(anio:)` y `descargaMunicipios()` pesan varios MB.

## Tests

```bash
swift test                      # sin red
CEROCOMA_EN_VIVO=1 swift test   # contra la API real
```

## Datos

Los datos son de [api.cerocoma.net](https://api.cerocoma.net), bajo licencia CC BY 4.0: cita la fuente al mostrarlos.

## Agradecimientos

Gracias a [Cerocoma](https://api.cerocoma.net) y al equipo de Fichiando por reunir, ordenar y ofrecer gratis
estos datos a través de [api.cerocoma.net](https://api.cerocoma.net). Sin su trabajo este paquete no existiría.

## Licencia

El código de este paquete se publica bajo licencia [MIT](LICENSE). Los datos no: son de la API y mantienen
su propia licencia (CC BY 4.0).
