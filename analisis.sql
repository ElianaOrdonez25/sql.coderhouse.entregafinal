-- =====================================================================
-- analisis.sql — Capstone EDA e-commerce (PostgreSQL)
-- Ejecutar después de estructura.sql.
-- Convención: los comentarios explican POR QUÉ se hace cada cosa
-- y qué decisión de negocio habilita el resultado.
-- =====================================================================


-- =====================================================================
-- 0. DIAGNÓSTICO DE CALIDAD DE DATOS
-- =====================================================================

-- Confirmamos los tipos reales antes de analizar: si fecha_pedido fuera
-- texto, los agrupamientos por mes darían resultados silenciosamente malos.
SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('clientes', 'productos', 'pedidos')
ORDER BY table_name, ordinal_position;

-- Cuantificamos los nulos en columnas críticas para decidir cómo tratarlos.
-- Resultado esperado: 4 precios nulos, 2 fechas nulas (de 70 pedidos).
SELECT
    COUNT(*)                                         AS total_pedidos,
    COUNT(*) FILTER (WHERE precio_unitario IS NULL)  AS precios_nulos,
    COUNT(*) FILTER (WHERE fecha_pedido    IS NULL)  AS fechas_nulas
FROM pedidos;

-- Otros chequeos de integridad: deben devolver 0 filas/0 casos.
-- Pedidos duplicados (mismo cliente, producto, fecha, cantidad): inflarían ventas.
SELECT cliente_id, producto_id, fecha_pedido, cantidad, COUNT(*) AS repeticiones
FROM pedidos
GROUP BY cliente_id, producto_id, fecha_pedido, cantidad
HAVING COUNT(*) > 1;

-- Pedidos con fecha en el futuro o previa al registro del cliente: serían
-- errores de captura que distorsionan el análisis temporal.
SELECT p.pedido_id, p.fecha_pedido, c.fecha_registro
FROM pedidos p
JOIN clientes c ON c.cliente_id = p.cliente_id
WHERE p.fecha_pedido > CURRENT_DATE
   OR p.fecha_pedido < c.fecha_registro;

-- Precios en cero o negativos: la vista usa NULLIF para tratar el cero como faltante
-- (así COALESCE lo reemplaza). Este chequeo confirma si hace falta; los negativos se corregirían en origen.
SELECT COUNT(*) AS precios_invalidos
FROM pedidos
WHERE precio_unitario <= 0;

-- Un producto sin categoría quedaría invisible en cualquier reporte
-- agrupado por categoría si no lo etiquetamos explícitamente.
SELECT producto_id, nombre
FROM productos
WHERE categoria IS NULL;


-- =====================================================================
-- 1. LIMPIEZA: vista con los pedidos ya saneados
-- =====================================================================
-- Centralizamos la limpieza en una vista para que TODAS las consultas
-- usen la misma regla; si mañana cambia el criterio, se cambia en un solo lugar.
--
-- Decisiones de limpieza:
--  * precio_unitario nulo -> usamos el precio de lista del producto.
--    Supone que se vendió sin descuento; es la estimación más conservadora
--    y evita subestimar ingresos por datos faltantes.
--  * categoria nula -> 'Sin categoría', para que el producto aparezca
--    en los rankings en lugar de desaparecer.
--  * fecha_pedido nula -> NO se imputa. Inventar una fecha contaminaría
--    el análisis temporal; esos pedidos se excluyen solo de la consulta 2.
CREATE OR REPLACE VIEW v_pedidos_limpios AS
SELECT
    p.pedido_id,
    p.cliente_id,
    p.producto_id,
    p.fecha_pedido,
    p.cantidad,
    COALESCE(NULLIF(p.precio_unitario, 0), pr.precio_lista)  AS precio_unitario,
    p.cantidad * COALESCE(NULLIF(p.precio_unitario, 0), pr.precio_lista) AS importe,
    COALESCE(pr.categoria, 'Sin categoría')       AS categoria,
    pr.nombre                                     AS producto
FROM pedidos  p
JOIN productos pr ON pr.producto_id = p.producto_id;


-- =====================================================================
-- 2. TOP 5 CLIENTES POR GASTO TOTAL
-- =====================================================================
-- Objetivo de negocio: identificar a los clientes que más aportan para
-- priorizarlos en programas de fidelización y atención personalizada.
-- Incluimos el número de pedidos para distinguir "compra mucho" de
-- "compra caro".
SELECT
    c.nombre,
    c.ciudad,
    COUNT(*)           AS num_pedidos,
    SUM(v.importe)     AS gasto_total,
    -- Porcentaje sobre las ventas totales: mide la dependencia del negocio
    -- respecto de unos pocos clientes (riesgo de concentración).
    ROUND(100 * SUM(v.importe) / SUM(SUM(v.importe)) OVER (), 1) AS pct_ventas
FROM v_pedidos_limpios v
JOIN clientes c ON c.cliente_id = v.cliente_id
GROUP BY c.cliente_id, c.nombre, c.ciudad
ORDER BY gasto_total DESC
LIMIT 5;
-- Nota: el porcentaje se calcula sobre TODOS los clientes porque la
-- window function se evalúa antes del LIMIT.


-- =====================================================================
-- 3. VENTAS TOTALES POR MES
-- =====================================================================
-- Objetivo de negocio: detectar estacionalidad para planear inventario
-- y calendario de campañas.
-- DATE_TRUNC conserva el orden cronológico real (a diferencia de ordenar
-- por nombre de mes) y evita mezclar años distintos.
SELECT
    DATE_TRUNC('month', fecha_pedido)::DATE AS mes,
    COUNT(*)                                AS num_pedidos,
    SUM(importe)                            AS ventas
FROM v_pedidos_limpios
-- Excluimos fechas nulas: sin fecha no se puede asignar un mes.
WHERE fecha_pedido IS NOT NULL
GROUP BY 1
ORDER BY 1;
-- Ojo al interpretar: el último mes del dataset (octubre de 2026) está
-- incompleto, así que su caída no debe leerse como baja real de demanda.


-- =====================================================================
-- 4. LOS 3 PRODUCTOS MENOS VENDIDOS
-- =====================================================================
-- Objetivo de negocio: encontrar candidatos a liquidar, rediseñar su
-- oferta o sacar del catálogo para liberar capital inmovilizado.
-- Partimos de productos con LEFT JOIN: un INNER JOIN dejaría fuera
-- justamente los productos con cero ventas, que son los más relevantes.
SELECT
    pr.nombre,
    COALESCE(pr.categoria, 'Sin categoría')  AS categoria,
    COALESCE(SUM(p.cantidad), 0)             AS unidades_vendidas
FROM productos pr
LEFT JOIN pedidos p ON p.producto_id = pr.producto_id
GROUP BY pr.producto_id, pr.nombre, pr.categoria
-- Desempate por nombre para que el resultado sea determinista.
ORDER BY unidades_vendidas ASC, pr.nombre
LIMIT 3;


-- =====================================================================
-- 5. RANKING DE PRODUCTOS DENTRO DE CADA CATEGORÍA (RANK)
-- =====================================================================
-- Objetivo de negocio: ver qué producto "carga" cada categoría y qué tan
-- dependiente es de un único best seller.
-- PARTITION BY reinicia el ranking en cada categoría; así comparamos
-- productos contra sus pares y no contra todo el catálogo.
-- RANK() (y no ROW_NUMBER) para que un empate real comparta posición
-- en lugar de favorecer arbitrariamente a uno.
SELECT
    categoria,
    producto,
    SUM(importe) AS ingresos,
    RANK() OVER (PARTITION BY categoria ORDER BY SUM(importe) DESC) AS ranking_en_categoria
FROM v_pedidos_limpios
GROUP BY categoria, producto
ORDER BY categoria, ranking_en_categoria;


-- =====================================================================
-- 6. PESO DE CADA CATEGORÍA EN LAS VENTAS (consulta de apoyo)
-- =====================================================================
-- Complementa la 5: mide cuánto del negocio depende de cada categoría.
SELECT
    categoria,
    COUNT(*)     AS num_pedidos,
    SUM(importe) AS ingresos,
    ROUND(100 * SUM(importe) / SUM(SUM(importe)) OVER (), 1) AS pct_ingresos
FROM v_pedidos_limpios
GROUP BY categoria
ORDER BY ingresos DESC;
