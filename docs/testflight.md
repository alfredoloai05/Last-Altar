# Probar LAST ALTAR en el iPhone

El flujo manual **LAST ALTAR · TestFlight interno** está en `codemagic.yaml`, en la raíz de la rama `hito/02`. Genera un IPA firmado y lo sube a App Store Connect para probarlo con usuarios internos. No publica la aplicación en la tienda.

## Primera configuración

1. En [Apple Developer](https://developer.apple.com/account/resources/identifiers/list), comprueba si existe el identificador explícito `club.lastaltar.lastAltar`. Si falta, registra un App ID para la aplicación. Si ya registraste el juego con otro identificador, usa ese mismo valor en las tres configuraciones de Runner y en el YAML antes de compilar.
2. En [App Store Connect](https://appstoreconnect.apple.com/apps), crea la ficha de iOS si aún no existe. Selecciona el identificador anterior. Puedes usar LAST ALTAR como nombre y `LASTALTAR-IOS` como SKU si están disponibles.
3. En la cuenta o equipo de Codemagic al que pertenece el repositorio, abre la integración **Apple Developer Portal**. Consulta el nombre de la integración de App Store Connect en **Manage keys**. Al iniciar la compilación, introduce solo ese nombre en `apple_integration`. El archivo de la clave y su contenido deben permanecer en Codemagic. Si necesitas una clave nueva, configura la clave de equipo directamente en Codemagic. Guarda los datos de acceso fuera del repositorio.
4. En **Code signing identities**, comprueba que existe un certificado **Apple Distribution** utilizable y un perfil **App Store** para el identificador del juego, asociados entre sí y vigentes. Puedes usar un certificado existente con su clave privada. Si falta el perfil, créalo en [Profiles](https://developer.apple.com/account/resources/profiles/list) con el mismo certificado y usa **Fetch profiles** o importa el perfil en Codemagic. Evita revocar certificados de otras aplicaciones.

## Comprobar el registro

Si aún faltan los perfiles de firma, puedes seleccionar **LAST ALTAR · Comprobar iOS y registro de Apple**. Con el mismo nombre de integración, este flujo consulta el identificador y la ficha exactos del juego y compila iOS sin firma. Revisa los dos primeros pasos del registro de compilación. Una consulta sin coincidencias significa que la integración no encontró ese elemento. Este flujo no crea registros, no modifica certificados y no sube paquetes.

## Compilar e instalar

1. Abre Last-Altar en Codemagic, selecciona `hito/02` en **Branch** y pulsa **Check for configuration files**.
2. En **Start new build** elige esa misma rama y **LAST ALTAR · TestFlight interno**. Introduce el nombre de la integración en `apple_integration` y comprueba el commit antes de iniciar la compilación. Cada ejecución usa el contador del proyecto más 2, que corresponde al número inicial del repositorio. Si hay compilaciones previas con un número superior en esa versión de Apple, aumenta el desplazamiento antes de subir.
3. Cuando Apple termine el procesamiento, abre **App Store Connect → LAST ALTAR → TestFlight**. Si Apple pide información de cumplimiento, resuélvela en esa ficha. En **Pruebas internas**, crea o elige tu grupo, añade tu usuario y asigna la compilación si el grupo no la recibe automáticamente.
4. En el iPhone abre [TestFlight](https://apps.apple.com/app/testflight/id899247664) con la cuenta invitada, acepta la invitación e instala el juego. Prueba primero la creación, minimizar, reanudar, guardar y volver a abrir en modo avión.

La opción de exportación `testFlightInternalTestingOnly` limita el paquete a usuarios internos. Los indicadores `submit_to_testflight` y `submit_to_app_store` controlan el envío a revisión. Ambos quedan desactivados. Los pushes al repositorio no inician este flujo manual.

[Configuración de Flutter en Codemagic](https://docs.codemagic.io/yaml-quick-start/building-a-flutter-app/) · [Firma iOS](https://docs.codemagic.io/yaml-code-signing/signing-ios/) · [Subida a App Store Connect](https://docs.codemagic.io/yaml-publishing/app-store-connect/) · [Grupos internos de Apple](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/)

## Preparación opcional del perfil

El flujo manual **LAST ALTAR · Registrar identificador y perfil iOS** registra únicamente `club.lastaltar.lastAltar` si falta. Si ya existe un perfil App Store activo para ese identificador, lo conserva. Si falta y hay un único certificado Apple Distribution en la cuenta, crea el perfil con ese certificado. No genera ni revoca certificados. Si hay más de uno, elige el adecuado en Apple Developer y crea el perfil allí. Después, importa el perfil del juego en **Code signing identities** y crea la ficha en App Store Connect antes de ejecutar TestFlight.

## Consultar una subida

El flujo manual **LAST ALTAR · Consultar TestFlight** usa la misma integración de Apple. Muestra el estado de procesamiento y de pruebas internas de la última compilación iOS. Solo consulta App Store Connect. No compila el juego, sube archivos ni envía invitaciones.
