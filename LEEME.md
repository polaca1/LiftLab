# LiftLab · beta nativa para iPhone

Experiencia educativa en inglés, sin red ni dependencias. Requiere iOS 17 o posterior. Código SwiftUI, Core Haptics y AVFoundation. Adaptada del concepto incluido en LiftLab-proyecto.zip.

## Abrir e instalar

1. En un Mac con Xcode 16 o posterior, abre `LiftLab.xcodeproj`.
2. En el target LiftLab → Signing & Capabilities, elige tu Team y cambia el Bundle Identifier por uno único.
3. Conecta tu iPhone, activa Developer Mode si iOS lo solicita y selecciónalo como destino.
4. Pulsa Run (⌘R). No requiere permisos de micrófono, cámara o red.

Una cuenta personal permite probar en tu dispositivo con las limitaciones de firma de Apple. Para TestFlight necesitas Apple Developer Program, firma y distribución desde Xcode/App Store Connect. Este ZIP es el proyecto fuente, no un IPA firmado.

## Recorrido (aprox. 3 minutos)

Inicio → experimento (arrastra hacia abajo o usa Lift load +) → comparación → reto. Alterna Fixed/Moving y observa cómo fuerza × cuerda conserva la energía. La carga permanece elevada para facilitar la exploración: no se simula caída libre ni inercia. La háptica es una metáfora sensorial de la cuerda, no una resistencia física real del teléfono.

## Comprobar en Mac

```sh
xcodebuild -project LiftLab.xcodeproj -scheme LiftLab -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
swiftc LiftLab/Physics.swift Checks/main.swift -o /tmp/liftlab-physics
/tmp/liftlab-physics
```

En iPhone real: probar ambas poleas hasta 1 m, reset, arrastre inverso, reto correcto/incorrecto, volumen cero, interruptor silencio, háptica desactivada, salir y regresar de segundo plano. Comprobar VoiceOver, tamaños grandes de texto, orientación horizontal y Reduce Motion. El simulador no permite evaluar la háptica.

## Estado de verificación

Proyecto y referencias revisados estáticamente en Linux. No hay Xcode, SDK de iOS ni compilador Swift en este entorno: no se ha compilado ni ejecutado la app. Las comprobaciones Swift están incluidas para ejecutarlas en Mac. La fluidez, audio y háptica quedan pendientes de prueba física. El proyecto incluye un icono original.

## Swift Student Challenge

Esta es una beta de exploración, no una candidatura lista para enviar. Verifica los requisitos actuales en https://developer.apple.com/swift-student-challenge/ antes de decidir formato de entrega, versión de herramientas, fechas y elegibilidad. Las reglas futuras citadas en el material original no se han validado aquí. Si se exige App Playground, habrá que adaptar el empaquetado. Personaliza la narrativa, entiende el código y documenta honestamente la ayuda recibida según las reglas vigentes. No se garantiza selección ni premio.

No se usa nospeaker ni material externo. Audio generado por código. No se han añadido sensores ni permisos sin una función educativa concreta.


## GitHub Actions

Cada cambio en `main` compila para iPhone y publica el artefacto `LiftLab-unsigned-IPA`. Contiene `LiftLab-unsigned.ipa` y su hash SHA-256. El iPhone requiere que este archivo pase por un flujo de firma antes de instalarlo.

Para exportar un IPA Ad Hoc, configura estos secretos en **Settings → Secrets and variables → Actions**.

| Secreto | Valor |
| --- | --- |
| `IOS_CERTIFICATE_BASE64` | Certificado Apple Distribution exportado como archivo .p12 con su clave privada, codificado en Base64 |
| `IOS_CERTIFICATE_PASSWORD` | Contraseña del .p12, si la tiene |
| `IOS_PROFILE_BASE64` | Perfil Ad Hoc asociado al certificado, a un App ID explícito y a los iPhone registrados, codificado en Base64 |

En macOS puedes copiar cada archivo en Base64 con `base64 -i archivo | pbcopy`. Guarda cada valor únicamente como secreto de Actions. Luego ejecuta **Actions → LiftLab iPhone → Run workflow → signed**. El artefacto `LiftLab-signed-IPA` contiene `LiftLab.ipa` para los dispositivos autorizados por el perfil.
