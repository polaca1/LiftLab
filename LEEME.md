# LiftLab · compilación y prueba

La beta 0.2 usa Xcode 27 y requiere iOS 27 o posterior. El recorrido y los recursos se incluyen en el proyecto y funcionan sin internet.

1. Abre `LiftLab.xcodeproj` en un Mac con Xcode 27 o posterior.
2. En **Signing & Capabilities**, elige tu equipo y un identificador de app único.
3. Selecciona tu iPhone como destino, activa el modo de desarrollador si iOS lo pide y pulsa **Run**.

Para ejecutar las comprobaciones del modelo:

```sh
swiftc LiftLab/Physics.swift Checks/main.swift -o /tmp/liftlab-physics
/tmp/liftlab-physics
```

En un iPhone real, comprueba los dos arrastres, el botón de alternativa, el foco de VoiceOver al cambiar de escena, tamaños grandes de texto, Reducir movimiento, silencio, vibración y vuelta desde segundo plano. La intensidad de Core Haptics requiere un teléfono compatible.

## GitHub Actions

Los cambios en `main` compilan y publican `LiftLab-unsigned-IPA` con su SHA-256. Ejecuta el flujo manualmente con **publish_beta** para publicar una versión preliminar con el archivo sin firma y las notas del changelog.

Para exportar un IPA Ad Hoc, usa un entorno de distribución privado y configura estos secretos en **Settings → Secrets and variables → Actions**.

| Secreto | Valor |
| --- | --- |
| `IOS_CERTIFICATE_BASE64` | Certificado Apple Distribution y clave privada en un .p12 codificado en Base64 |
| `IOS_CERTIFICATE_PASSWORD` | Contraseña del .p12, si la tiene |
| `IOS_PROFILE_BASE64` | Perfil Ad Hoc para un App ID explícito y los dispositivos registrados, codificado en Base64 |

En macOS puedes copiar cada archivo en Base64 con `base64 -i archivo | pbcopy`. Guarda cada valor como secreto de Actions y ejecuta el flujo manualmente con **signed**. El artefacto `LiftLab-signed-IPA` contiene la compilación para los iPhone autorizados.
