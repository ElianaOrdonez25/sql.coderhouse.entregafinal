# Capstone: Análisis exploratorio de ventas de un e-commerce (PostgreSQL)

## Problema de negocio

Una tienda online de electrónica, hogar, deportes y libros quiere responder cuatro preguntas para decidir dónde enfocar su esfuerzo comercial:

1. ¿Quiénes son los clientes que más aportan y cuánto depende el negocio de ellos?
2. ¿Hay estacionalidad en las ventas que deba considerar al planear inventario y campañas?
3. ¿Qué productos no se están moviendo y ocupan espacio en el catálogo?
4. ¿Qué productos sostienen cada categoría?

## Dataset

Dataset sintético y reproducible (se carga completo con `estructura.sql`), con tres tablas:

| Tabla | Filas | Contenido |
|---|---|---|
| `clientes` | 15 | nombre, ciudad, fecha de registro |
| `productos` | 12 | nombre, categoría, precio de lista |
| `pedidos` | 70 | cliente, producto, fecha, cantidad, precio unitario (enero a octubre de 2026) |

Al ser datos sintéticos, los hallazgos ilustran el método de análisis y no deben leerse como conclusiones sobre un negocio real.

### Calidad de datos y limpieza

Se introdujeron nulos deliberadamente en columnas críticas para practicar su tratamiento:

| Problema | Cantidad | Decisión | Por qué |
|---|---|---|---|
| `precio_unitario` nulo | 4 pedidos | `COALESCE` con el `precio_lista` del producto | Es la estimación más conservadora (supone venta sin descuento) y evita subestimar ingresos |
| `categoria` nula | 1 producto (Agenda 2026) | `COALESCE` a `'Sin categoría'` | Si no, el producto desaparecería de los reportes por categoría |
| `fecha_pedido` nula | 2 pedidos (619.000 en ventas) | No se imputa; se excluyen solo del análisis mensual | Inventar una fecha distorsionaría la serie temporal. Sí cuentan en los demás análisis |

La limpieza vive en la vista `v_pedidos_limpios`, de modo que todas las consultas aplican la misma regla.

## Hallazgos principales

Ventas totales del periodo: **14.203.200**.

### 1. El negocio depende de muy pocos clientes
Los 5 mejores clientes generan cerca del **71%** de las ventas, y solo los dos primeros (Ana Gómez con 20,2% y Laura Núñez con 19,3%) concentran casi el **40%**.

| Cliente | Ciudad | Pedidos | Gasto total | % ventas |
|---|---|---|---|---|
| Ana Gómez | Bogotá | 15 | 2.871.700 | 20,2% |
| Laura Núñez | Medellín | 10 | 2.736.000 | 19,3% |
| María Rojas | Barranquilla | 7 | 1.672.000 | 11,8% |
| Valentina Cruz | Barranquilla | 6 | 1.443.000 | 10,2% |
| Andrés Mejía | Medellín | 6 | 1.332.000 | 9,4% |

**Interpretación:** es un riesgo de concentración. Perder a uno solo de los dos primeros recortaría la facturación en cerca de una quinta parte. Conviene un programa de fidelización para este grupo y, a la vez, una estrategia para convertir a los clientes ocasionales en recurrentes. Un detalle útil: Ana compra con mucha frecuencia (15 pedidos) y Laura gasta casi lo mismo con 10, lo que sugiere que Laura compra artículos de mayor valor.

### 2. Las ventas son irregulares y con picos en febrero y junio
| Mes | Pedidos | Ventas |
|---|---|---|
| Ene | 5 | 750.000 |
| **Feb** | 8 | **1.855.000** |
| Mar | 7 | 1.326.500 |
| Abr | 7 | 1.619.200 |
| May | 6 | 1.620.000 |
| **Jun** | 8 | **1.826.000** |
| Jul | 9 | 1.371.000 |
| Ago | 6 | 1.000.000 |
| Sep | 5 | 1.300.500 |
| Oct* | 7 | 916.000 |

\* Octubre está incompleto (los datos llegan hasta el 27), así que su valor es una cota inferior, no una caída real.

**Interpretación:** enero es el mes más flojo y febrero el más fuerte, por lo que vale la pena investigar qué impulsó febrero (una campaña, una fecha especial) para replicarlo. Julio tiene el mayor número de pedidos (9) pero ventas menores que junio: se vendió más cantidad de artículos baratos, una señal de que el ticket promedio cayó. Con solo 10 meses de datos no se puede afirmar estacionalidad anual; haría falta al menos un año completo adicional para confirmarla.

### 3. Productos que no rotan
| Producto | Categoría | Unidades vendidas |
|---|---|---|
| Agenda 2026 | Sin categoría | 0 |
| Libro de SQL | Libros | 3 |
| Mancuernas 10kg | Deportes | 3 |

**Interpretación:** la Agenda 2026 no registró ninguna venta en diez meses; al ser un producto de fecha, cada mes que pasa pierde valor, así que es candidata a liquidación inmediata. Además no tiene categoría asignada, lo que puede explicar que nadie la encuentre al navegar el catálogo: es un problema de datos con impacto comercial. Libro de SQL y Mancuernas venden poco pero no nada: conviene probar promociones antes de descontinuarlos.

### 4. Cada categoría depende de uno o dos productos estrella
| Categoría | Producto #1 (ingresos) | Producto #2 |
|---|---|---|
| Electrónica | Auriculares Bluetooth (5.382.000) | Teclado mecánico (2.000.000) |
| Hogar | Set de sartenes (2.247.000) | Lámpara LED (1.161.000) |
| Deportes | Balón de fútbol (655.500) | Mancuernas 10kg (390.000) |
| Libros | Novela best seller (312.000) | Libro de SQL (255.200) |

**Interpretación:** los Auriculares Bluetooth por sí solos aportan casi el **38%** de todas las ventas. Es un producto crítico: un quiebre de stock o un problema con el proveedor tendría un impacto desproporcionado.

### 5. Electrónica es el motor del negocio
| Categoría | Ingresos | % del total |
|---|---|---|
| Electrónica | 8.257.000 | 58,1% |
| Hogar | 4.123.500 | 29,0% |
| Deportes | 1.255.500 | 8,8% |
| Libros | 567.200 | 4,0% |

**Interpretación:** Libros apenas aporta el 4% de las ventas. Puede cumplir un rol de atracción, pero si no lo cumple conviene reasignar espacio y presupuesto de marketing hacia Electrónica y Hogar.

### Recomendaciones

1. Lanzar un programa de retención para los 5 mejores clientes y medir el riesgo de concentración periódicamente.
2. Liquidar la Agenda 2026 y corregir su categoría en el catálogo.
3. Asegurar abastecimiento de los Auriculares Bluetooth y evaluar productos complementarios (por ejemplo, el cargador rápido) para reducir la dependencia.
4. Investigar qué ocurrió en febrero y junio para replicarlo, y completar un año de datos antes de planear por estacionalidad.

## Cómo ejecutar el código

Requisitos: PostgreSQL 12 o superior. Funciona desde psql, DBeaver o pgAdmin.

**1. Crear la base de datos** `capstone_project`:

```bash
createdb capstone_project
```

(En DBeaver o pgAdmin: clic derecho en *Databases* → *Create* → *Database*, con el nombre `capstone_project`.)

**2. Crear tablas y cargar datos:** abre `estructura.sql` conectado a `capstone_project` y ejecútalo completo (en DBeaver, *Execute Script* con Alt+X).

```bash
psql -d capstone_project -f estructura.sql
```

**3. Ejecutar el análisis:** abre `analisis.sql` sobre la misma base y ejecútalo como script.

```bash
psql -d capstone_project -f analisis.sql
```

`analisis.sql` empieza con consultas de diagnóstico, crea la vista `v_pedidos_limpios` y luego resuelve cinco consultas de análisis, todas comentadas. El script de estructura es repetible: borra y recrea las tablas.

## Estructura del repositorio

```
├── estructura.sql   # tablas, tipos, restricciones y datos
├── analisis.sql     # diagnóstico, limpieza y consultas de análisis
└── README.md        # problema, hallazgos y cómo ejecutar
```
