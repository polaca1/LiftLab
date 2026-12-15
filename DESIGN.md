# Diseño de El peso de levantar

LiftLab tiene una idea que sí merece una presentación propia: con dos máquinas casi iguales puedes mostrar una diferencia física que suele explicarse con fórmulas. La prueba de diseño es que, después de verlas juntas, alguien pueda explicar por qué la segunda necesita más cuerda. Si solo recuerda el giro de la cámara, la pieza no le ha enseñado lo suficiente.

| Escena | Qué hace la persona | Qué muestra la maqueta |
| --- | --- | --- |
| Polea fija | Agarra y arrastra el tramo libre de cuerda en la propia maqueta. | El extremo baja lo que la carga sube. |
| Polea móvil | Tira de nuevo, con pausas si lo necesita. | La polea inferior se mueve con la carga. Dos tramos comparten su peso. |
| Las dos juntas | Agarra cualquier cabo y, tras el primer tope, continúa desde la cuerda azul. | Con 1 m de cuerda, una carga llega a 1 m y la otra se queda en 0,5 m. La primera queda en el tope mientras la segunda termina la elevación. |
| Cierre | Mira el resultado o repite el recorrido. | La misma elevación consume unos 98 J en ambas configuraciones ideales. |

RealityKit mantiene la geometría instalada y actualiza sus transformaciones al mover la cuerda. La cámara se asienta antes de quedar fija para cada experimento. Alrededor de tres minutos, el recorrido deja tiempo para observar y repetir. El avance depende del gesto y no de un temporizador.

La velocidad efectiva en la cuerda determina la velocidad de reproducción y el volumen del roce. Solo suena cuando la maqueta se mueve. La partitura se reproduce con un solo nodo continuo. El movimiento abre un filtro de paso bajo y ajusta el volumen, conservando el punto de reproducción entre escenas. Una vibración discreta acompaña las marcas de desplazamiento. Los sonidos de cuerda y tope se generan localmente con `Tools/foley.py`. El modelo no simula fricción ni inercia: el sonido y la vibración ayudan a percibir el recorrido.

El gesto solo empieza dentro de una tolerancia de 24 puntos respecto al tramo libre proyectado desde RealityKit. Un metro se convierte en la distancia visible que recorre la cuerda en ese encuadre. Cuando la fija llega al tope, su cabo deja de aceptar tirones. Cuerda, altura y fuerza tienen etiquetas y aparecen con el mecanismo correspondiente.

### Referencias de interfaz y de concurso

- **SwiftUI Pro**, de Paul Hudson, para dar espacio a textos en ambos idiomas, usar fuentes del sistema y reservar áreas táctiles de 44 puntos. [Skill y referencias](https://github.com/twostraws/SwiftUI-Agent-Skill/tree/main/swiftui-pro)
- **SwiftUI Expert**, de Antoine van der Lee, para aislar las actualizaciones continuas al escenario y al transporte, y obtener los cambios de rótulo de la escena actual. [Skill y referencias](https://github.com/AvdLee/swiftui-agent-skill/tree/main/skills/swiftui-expert-skill)
- **SwiftUI Animation**, de James Rocha. Usa transiciones breves ligadas a una acción y mantén la respuesta del gesto directa. Aquí se reserva el movimiento de cámara para los cambios de escena y se actualiza la cuerda sin interpolar el dedo. [Skill](https://github.com/jamesrochabrun/skills/tree/main/skills/swiftui-animation)
- **Apple HIG**, para que el movimiento describa el mecanismo y para respetar Reducir movimiento. En ese modo la cámara permanece frontal; el mecanismo sigue el dedo para conservar la demostración. [Motion](https://developer.apple.com/design/human-interface-guidelines/motion) · [Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics) · [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)
- **Distinguished Winners**. *Yume’s Spellbook* explica un concepto abstracto con una experiencia concreta. *Steady Hands* reduce el ruido visual y adapta la interfaz al público. *Pitch Coach* ofrece respuesta cuando es posible conectar la causa con el efecto. *Asuo* incorpora una vía accesible al diseñar la interacción. En LiftLab las decisiones correspondientes son una sola demostración física, el negro como fondo, la comparación en el mismo encuadre y controles con VoiceOver y rótulos visibles. [Galería](https://developer.apple.com/swift-student-challenge/distinguished-winners/) · [Perfiles de 2026](https://www.apple.com/newsroom/2026/05/ai-meets-accessibility-in-this-years-swift-student-challenge/)

La música es instrumental y se genera desde `Tools/score.py` sin muestras ni servicios externos. La beta se presenta en español a petición del autor y ofrece una opción en inglés. Apple exige contenido en inglés en la entrega oficial y pide declarar el uso de IA y demostrar contribuciones individuales significativas. Codex asistió en la investigación, diseño, programación y síntesis de música de esta beta. [Condiciones 2027](https://developer.apple.com/swift-student-challenge/policy/)
