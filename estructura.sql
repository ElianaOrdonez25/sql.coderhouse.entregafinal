-- =====================================================================
-- estructura.sql — Capstone EDA e-commerce (PostgreSQL)
-- Crea las 3 tablas e inserta un dataset sintético reproducible
-- (15 clientes, 12 productos, 70 pedidos de enero a octubre de 2026).
--
-- PASO PREVIO (manual): crear la base de datos y conectarse a ella.
--   * psql / terminal:  createdb capstone_project
--   * DBeaver / pgAdmin: clic derecho en Databases > Create > Database,
--     nombre "capstone_project"; luego abrir este script sobre esa base.
-- (CREATE DATABASE no puede ejecutarse dentro de una transacción ni
--  mezclarse con el resto del script, por eso se hace aparte.)
--
-- Compatible con cualquier cliente SQL (sin comandos exclusivos de psql).
-- =====================================================================

-- Repetible: borramos las tablas si existen (en orden inverso a sus dependencias).
DROP TABLE IF EXISTS pedidos;
DROP TABLE IF EXISTS productos;
DROP TABLE IF EXISTS clientes;

CREATE TABLE clientes (
    cliente_id     SERIAL PRIMARY KEY,
    nombre         VARCHAR(100) NOT NULL,
    ciudad         VARCHAR(60)  NOT NULL,
    fecha_registro DATE         NOT NULL
);

CREATE TABLE productos (
    producto_id  SERIAL PRIMARY KEY,
    nombre       VARCHAR(100)  NOT NULL,
    -- Nullable a propósito: en datos reales la categoría suele llegar incompleta.
    categoria    VARCHAR(50),
    -- NUMERIC y no FLOAT: con dinero no queremos errores de redondeo binario.
    precio_lista NUMERIC(12,2) NOT NULL CHECK (precio_lista > 0)
);

CREATE TABLE pedidos (
    pedido_id       SERIAL PRIMARY KEY,
    cliente_id      INTEGER NOT NULL REFERENCES clientes(cliente_id),
    producto_id     INTEGER NOT NULL REFERENCES productos(producto_id),
    -- fecha_pedido y precio_unitario aceptan NULL a propósito para simular
    -- los problemas de calidad que la fase de limpieza debe resolver.
    fecha_pedido    DATE,
    cantidad        INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(12,2)
);

-- Los JOIN y filtros del análisis recorren estas columnas constantemente.
CREATE INDEX idx_pedidos_cliente  ON pedidos(cliente_id);
CREATE INDEX idx_pedidos_producto ON pedidos(producto_id);

-- ---------------------------------------------------------------------
-- Datos
-- ---------------------------------------------------------------------
INSERT INTO clientes (nombre, ciudad, fecha_registro) VALUES
  ('Ana Gómez', 'Bogotá', '2025-06-01'),
  ('Luis Pérez', 'Medellín', '2025-06-11'),
  ('María Rojas', 'Barranquilla', '2025-06-21'),
  ('Carlos Díaz', 'Cali', '2025-07-01'),
  ('Sofía Torres', 'Bogotá', '2025-07-11'),
  ('Andrés Mejía', 'Medellín', '2025-07-21'),
  ('Valentina Cruz', 'Barranquilla', '2025-07-31'),
  ('Jorge Ruiz', 'Cali', '2025-08-10'),
  ('Camila Vega', 'Bogotá', '2025-08-20'),
  ('Daniel Soto', 'Cartagena', '2025-08-30'),
  ('Laura Núñez', 'Medellín', '2025-09-09'),
  ('Felipe Ortiz', 'Barranquilla', '2025-09-19'),
  ('Paula Castro', 'Cali', '2025-09-29'),
  ('Mateo Silva', 'Bogotá', '2025-10-09'),
  ('Isabela Mora', 'Cartagena', '2025-10-19');

INSERT INTO productos (nombre, categoria, precio_lista) VALUES
  ('Auriculares Bluetooth', 'Electrónica', 180000.00),
  ('Teclado mecánico', 'Electrónica', 250000.00),
  ('Cargador rápido', 'Electrónica', 70000.00),
  ('Lámpara LED', 'Hogar', 90000.00),
  ('Set de sartenes', 'Hogar', 210000.00),
  ('Cojín decorativo', 'Hogar', 45000.00),
  ('Balón de fútbol', 'Deportes', 95000.00),
  ('Mancuernas 10kg', 'Deportes', 130000.00),
  ('Banda elástica', 'Deportes', 35000.00),
  ('Novela best seller', 'Libros', 52000.00),
  ('Libro de SQL', 'Libros', 88000.00),
  ('Agenda 2026', NULL, 30000.00);

INSERT INTO pedidos (cliente_id, producto_id, fecha_pedido, cantidad, precio_unitario) VALUES
  (3, 2, '2026-01-25', 1, 250000.00),
  (1, 6, '2026-09-17', 1, 40500.00),
  (5, 1, '2026-02-16', 2, 180000.00),
  (11, 1, '2026-04-25', 3, 180000.00),
  (14, 6, '2026-07-23', 1, NULL),
  (1, 9, '2026-05-29', 2, 35000.00),
  (1, 3, '2026-04-03', 1, 70000.00),
  (7, 3, '2026-10-08', 3, 63000.00),
  (1, 2, '2026-09-30', 2, 250000.00),
  (5, 10, NULL, 1, 52000.00),
  (2, 7, '2026-02-11', 2, 95000.00),
  (6, 3, '2026-08-18', 1, 70000.00),
  (1, 5, '2026-03-26', 1, 210000.00),
  (6, 1, '2026-02-09', 2, 180000.00),
  (12, 3, '2026-06-29', 2, 70000.00),
  (11, 1, '2026-02-17', 1, 180000.00),
  (7, 1, '2026-06-08', 3, 180000.00),
  (8, 4, '2026-07-17', 3, NULL),
  (13, 3, '2026-03-01', 2, 63000.00),
  (10, 1, '2026-05-07', 2, 180000.00),
  (12, 1, '2026-08-18', 2, 180000.00),
  (12, 8, '2026-10-09', 1, 130000.00),
  (15, 7, '2026-07-14', 1, 95000.00),
  (2, 2, '2026-04-30', 1, 250000.00),
  (7, 3, '2026-01-03', 1, 70000.00),
  (4, 6, '2026-03-06', 3, 45000.00),
  (14, 6, '2026-01-28', 2, 45000.00),
  (11, 9, '2026-10-14', 2, 35000.00),
  (5, 4, '2026-07-25', 1, 90000.00),
  (15, 4, '2026-02-26', 1, 90000.00),
  (1, 6, '2026-10-02', 1, 45000.00),
  (7, 1, '2026-04-17', 2, 180000.00),
  (7, 10, '2026-07-06', 2, 52000.00),
  (11, 11, '2026-08-27', 2, NULL),
  (1, 1, '2026-06-25', 3, 180000.00),
  (11, 2, '2026-01-12', 1, 250000.00),
  (6, 2, '2026-10-06', 1, 250000.00),
  (3, 6, '2026-02-16', 3, 45000.00),
  (6, 10, '2026-07-02', 1, 52000.00),
  (11, 3, '2026-04-25', 2, 70000.00),
  (15, 9, '2026-05-03', 2, 35000.00),
  (3, 5, NULL, 3, 189000.00),
  (1, 3, '2026-05-13', 1, 70000.00),
  (14, 4, '2026-06-28', 1, 81000.00),
  (1, 4, '2026-06-22', 1, 90000.00),
  (15, 6, '2026-01-01', 2, 45000.00),
  (3, 6, '2026-03-03', 2, 45000.00),
  (9, 4, '2026-04-02', 2, 90000.00),
  (3, 8, '2026-07-22', 2, 130000.00),
  (14, 7, '2026-03-29', 1, 85500.00),
  (7, 4, '2026-03-16', 2, NULL),
  (15, 6, '2026-06-29', 1, 45000.00),
  (1, 1, '2026-02-22', 2, 180000.00),
  (1, 11, '2026-04-10', 1, 79200.00),
  (2, 5, '2026-06-16', 1, 210000.00),
  (11, 1, '2026-07-01', 2, 180000.00),
  (11, 5, '2026-09-14', 1, 210000.00),
  (6, 1, '2026-08-14', 1, 180000.00),
  (10, 2, '2026-03-14', 2, 250000.00),
  (1, 1, '2026-09-23', 2, 180000.00),
  (11, 1, '2026-10-14', 1, 180000.00),
  (3, 7, '2026-09-17', 2, 95000.00),
  (10, 10, '2026-08-15', 1, 52000.00),
  (6, 5, '2026-05-22', 2, 210000.00),
  (11, 5, '2026-05-07', 3, 210000.00),
  (12, 10, '2026-10-14', 1, 52000.00),
  (1, 1, '2026-08-15', 1, 162000.00),
  (3, 1, '2026-06-05', 1, 180000.00),
  (1, 7, '2026-07-07', 1, 95000.00),
  (1, 4, '2026-02-18', 2, 90000.00);
