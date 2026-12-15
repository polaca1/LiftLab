# LiftLab · compilación y prueba

La beta 0.5 usa Xcode 27 y requiere iOS 27 o posterior. El recorrido y los recursos se incluyen en el proyecto y funcionan sin internet.

1. Abre `LiftLab.xcodeproj` en un Mac con Xcode 27 o posterior.
2. En **Signing & Capabilities**, elige tu equipo y un identificador de app único.
3. Selecciona tu iPhone como destino, activa el modo de desarrollador si iOS lo pide y pulsa **Run**.

Para ejecutar las comprobaciones del modelo:

```sh
swiftc LiftLab/Physics.swift LiftLab/Presentation.swift Checks/main.swift -o /tmp/liftlab-physics
/tmp/liftlab-physics
```

En un iPhone real, tira despacio, acelera, detén el dedo manteniendo el contacto y suelta. Comprueba que el sonido cambia y desaparece al parar. Repite con las dos poleas, el ajuste de cuerda con VoiceOver, música y efectos apagados por separado, VoiceOver y Reducir movimiento. En la escena comparativa verifica que, tras tirar de 1 m de cuerda, la fija está en 1 m y la móvil en 0,5 m. La música y los efectos se pueden regenerar con `python Tools/score.py` y `python Tools/foley.py`.

La beta pública incluye español e inglés. La compilación con la condición de Swift `SSC_ENGLISH_ONLY` selecciona solo la interfaz inglesa y quita el selector. Revisa antes de enviar que todo el contenido de la entrega cumple las [bases del concurso](https://developer.apple.com/swift-student-challenge/policy/).

## GitHub Actions

Los cambios en `main` compilan y publican `LiftLab-unsigned-IPA` con su SHA-256. Ejecuta el flujo manualmente con **publish_beta** para publicar una versión preliminar con el archivo sin firma y las notas del changelog.

Para exportar un IPA Ad Hoc, usa un entorno de distribución privado y configura estos secretos en **Settings → Secrets and variables → Actions**.

| Secreto | Valor |
| --- | --- |
| `IOS_CERTIFICATE_BASE64` | Certificado Apple Distribution y clave privada en un .p12 codificado en Base64 |
| `IOS_CERTIFICATE_PASSWORD` | Contraseña del .p12, si la tiene |
| `IOS_PROFILE_BASE64` | Perfil Ad Hoc para un App ID explícito y los dispositivos registrados, codificado en Base64 |

En macOS puedes copiar cada archivo en Base64 con `base64 -i archivo | pbcopy`. Guarda cada valor como secreto de Actions y ejecuta el flujo manualmente con **signed**. El artefacto `LiftLab-signed-IPA` contiene la compilación para los iPhone autorizados.
