# LiftLab para iPhone

LiftLab es un laboratorio interactivo de poleas. Arrastra la cuerda para levantar una carga de 10 kg, alterna entre una polea fija y una móvil y observa cómo cambian la fuerza y la distancia recorrida. Con una polea móvil ideal, aplicas la mitad de la fuerza y tiras del doble de cuerda para alcanzar la misma altura.

La beta requiere iOS 17 o posterior. La experiencia está en inglés y funciona sin conexión. El arrastre responde con vibraciones y sonido en los iPhone compatibles. Puedes ajustar el volumen y la háptica, usar un botón para levantar la carga y activar VoiceOver o Reducir movimiento desde iOS.

## Versiones

- [Descargas y notas de versión](https://github.com/polaca1/LiftLab/releases)
- [Historial de cambios](CHANGELOG.md)
- [Compilaciones de GitHub Actions](https://github.com/polaca1/LiftLab/actions/workflows/iphone.yml)

`LiftLab-unsigned.ipa` es la compilación para iPhone que produce Actions sin firma de Apple. Para instalarla directamente hace falta una compilación firmada y un perfil que autorice el dispositivo. Si tienes un Mac, también puedes instalar la app desde Xcode siguiendo los pasos de abajo.

## Ejecutar desde Xcode

1. Abre `LiftLab.xcodeproj` con Xcode 16 o posterior.
2. En **Signing & Capabilities**, elige tu equipo y un identificador de app único.
3. Selecciona tu iPhone como destino, activa el modo de desarrollador si iOS lo pide y pulsa **Run**.

Para ejecutar las comprobaciones del modelo de poleas desde la raíz del proyecto:

```sh
swiftc LiftLab/Physics.swift Checks/main.swift -o /tmp/liftlab-physics
/tmp/liftlab-physics
```

La [guía de pruebas y firma Ad Hoc](LEEME.md) recoge los pasos para exportar una compilación firmada desde GitHub Actions.
