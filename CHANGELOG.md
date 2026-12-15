# Historial de cambios

## 0.5.0 · Agarra la cuerda

- Polea operativa desde que se abre la app. El dedo agarra la cuerda visible en 3D.
- La partitura continúa durante todo el recorrido. El gesto modifica su filtro y volumen.
- Lecturas identificadas de cuerda, altura y fuerza. Tope independiente en la escena comparativa.

## 0.4.0 · Tira de la cuerda

- Control directo del recorrido con arrastre, alternativa de pasos y ajuste con VoiceOver.
- Roce de cuerda que sigue la velocidad, golpes al llegar al tope, háptica por recorrido y música que baja durante el tirón.
- Comparación con el mismo gesto: tras 1 m de cuerda, la fija ha llegado y la móvil va por la mitad.
- Texto en español más breve, encuadre fijo durante el gesto y avance controlado por la persona.

## 0.3.1 · Giro de la polea móvil

- El giro de la rueda inferior sigue el tramo anclado, que queda quieto en el punto de contacto mientras sube la carga.

## 0.3.0 · El peso de levantar

- Presentación automática de 3:00 en español, con opción en inglés.
- Puesta en escena negra con poleas, cuerda, carga y cámara en 3D con RealityKit.
- Banda sonora original, vibración suave y rótulos sincronizados.
- Comparación simultánea de las dos elevaciones, sin preguntas ni gestos obligatorios.
- Pausa, repetición, control de tiempo y modo con movimiento reducido.

## 0.2.0 · Light the coast

- Recorrido ilustrado dentro de un faro: sube la lente con dos poleas y enciende la luz.
- Montaje por escenas, haces de luz y mecanismos que se animan con el arrastre.
- La comparación aparece al final de las dos elevaciones. Se elimina el cuestionario.
- Sonido y vibración ligados al recorrido de la cuerda, controles alternativos y soporte de Reducir movimiento.
- Xcode 27 e iOS 27; build verificable en GitHub Actions.

## 0.1.0 · Beta inicial para iPhone

- Experimento táctil con poleas fija y móvil, una carga de 10 kg y lecturas de fuerza, cuerda y altura.
- Comparación del trabajo ideal y reto sobre la ventaja mecánica.
- Vibraciones con Core Haptics, sonido sintetizado localmente y ajustes independientes.
- Alternativa al gesto de arrastre y compatibilidad con VoiceOver y Reducir movimiento.
- Compilación para iPhone en GitHub Actions, comprobaciones del modelo físico y exportación Ad Hoc opcional.

El modelo omite el rozamiento y la masa de la cuerda y de las poleas. La sensación háptica y el audio quedan pendientes de comprobar en un iPhone real.
