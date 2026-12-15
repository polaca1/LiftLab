# Diseño de El peso de levantar

LiftLab tiene una idea que sí merece una presentación propia: con dos máquinas casi iguales puedes mostrar una diferencia física que suele explicarse con fórmulas. La prueba de diseño es que, después de verlas juntas, alguien pueda explicar por qué la segunda necesita más cuerda. Si solo recuerda el giro de la cámara, la pieza no le ha enseñado lo suficiente.

| Tiempo | Plano | Lo que se ve |
| --- | --- | --- |
| 0:00–0:33 | Apertura y escala | Aparecen las dos poleas sobre negro. La cámara se acerca a la carga y a la marca de altura. |
| 0:33–1:18 | Polea fija | La rueda gira en su soporte. El tramo libre baja la misma distancia que sube la carga. |
| 1:18–2:09 | Polea móvil | La rueda inferior sube junto a la carga. Se iluminan los dos tramos que comparten su peso. |
| 2:09–3:00 | Comparación y cierre | Las cargas suben juntas en ámbar y azul. Las cifras acompañan la imagen y la música termina sobre el principio físico. |

Las dos maquetas son geometría de RealityKit y se pueden encuadrar desde distintos ángulos. La cámara, la cuerda, los cortes, los rótulos y la pista se basan en la misma línea temporal. El modelo ideal usa una carga de 10 kg y una elevación de 1 m. La polea fija requiere 98,1 N y 1 m de cuerda. La móvil requiere 49,05 N y 2 m. El trabajo ideal en ambos casos es 98,1 J.

### Referencias de interfaz y de concurso

- **SwiftUI Pro**, de Paul Hudson, para dar espacio a textos en ambos idiomas, usar fuentes del sistema y reservar áreas táctiles de 44 puntos. [Skill y referencias](https://github.com/twostraws/SwiftUI-Agent-Skill/tree/main/swiftui-pro)
- **SwiftUI Expert**, de Antoine van der Lee, para aislar las actualizaciones continuas al escenario y al transporte, y obtener los cambios de rótulo de la escena actual. [Skill y referencias](https://github.com/AvdLee/swiftui-agent-skill/tree/main/skills/swiftui-expert-skill)
- **Apple HIG**, para que el movimiento describa el mecanismo y para respetar Reducir movimiento. En ese modo la cámara permanece frontal y se muestran dos estados estáticos de cada elevación. [Motion](https://developer.apple.com/design/human-interface-guidelines/motion) · [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)
- **Distinguished Winners**. *Yume’s Spellbook* explica un concepto abstracto con una experiencia concreta. *Steady Hands* reduce el ruido visual y adapta la interfaz al público. *Pitch Coach* ofrece respuesta cuando es posible conectar la causa con el efecto. *Asuo* incorpora una vía accesible al diseñar la interacción. En LiftLab las decisiones correspondientes son una sola demostración física, el negro como fondo, la comparación en el mismo encuadre y controles con VoiceOver y rótulos visibles. [Galería](https://developer.apple.com/swift-student-challenge/distinguished-winners/) · [Perfiles de 2026](https://www.apple.com/newsroom/2026/05/ai-meets-accessibility-in-this-years-swift-student-challenge/)

La música es instrumental y se genera desde `Tools/score.py` sin muestras ni servicios externos. La beta se presenta en español a petición del autor y ofrece una opción en inglés. Apple exige contenido en inglés en la entrega oficial y pide declarar el uso de IA y demostrar contribuciones individuales significativas. Codex asistió en la investigación, diseño, programación y síntesis de música de esta beta. [Condiciones 2027](https://developer.apple.com/swift-student-challenge/policy/)
