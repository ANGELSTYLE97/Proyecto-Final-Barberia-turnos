CREATE TABLE clientes (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    telefono VARCHAR(20)
);

CREATE TABLE empleados (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    rol VARCHAR(50) NOT NULL
);

CREATE TABLE servicios (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    precio DECIMAL(10, 2) NOT NULL
);

CREATE TABLE turnos (
    id SERIAL PRIMARY KEY,
    cliente_id INTEGER NOT NULL REFERENCES clientes(id),
    empleado_id INTEGER NOT NULL REFERENCES empleados(id),
    servicio_id INTEGER NOT NULL REFERENCES servicios(id),
    fecha_hora TIMESTAMP NOT NULL,
    estado VARCHAR(20) DEFAULT 'Pendiente'
);

ALTER TABLE turnos
ADD CONSTRAINT uq_cliente_fecha UNIQUE (cliente_id, fecha_hora);

ALTER TABLE turnos
ADD CONSTRAINT uq_empleado_fecha UNIQUE (empleado_id, fecha_hora);

ALTER TABLE turnos
ADD CONSTRAINT chk_estado
CHECK (estado IN ('Pendiente', 'Confirmado', 'Cancelado', 'Finalizado'));

CREATE INDEX idx_turnos_fecha ON turnos(fecha_hora);
CREATE INDEX idx_turnos_cliente ON turnos(cliente_id);
CREATE INDEX idx_turnos_empleado ON turnos(empleado_id);
CREATE INDEX idx_servicios_precio ON servicios(precio);

INSERT INTO servicios (nombre, precio) VALUES
('Fade Clasico', 400.00),
('Fade con Diseño', 550.00),
('Corte Clasico', 350.00),
('Corte + Barba', 750.00),
('Barba Premium', 450.00),
('Barba con Toalla Caliente', 600.00),
('Afeitado Clasico', 500.00),
('Tratamiento Capilar', 900.00),
('Mascarilla Facial', 700.00),
('Corte Infantil', 300.00);

INSERT INTO empleados (nombre, rol) VALUES
('Angel Tibo', 'Barbero'),
('Odalis Perez', 'Estilista'),
('Roberto Angel', 'Barbero'),
('Yaslina Sanchez', 'Estilista');

INSERT INTO clientes (nombre, telefono) VALUES
('Juan Perez', '809-123-4567'),
('Carlos Mendoza', '809-545-7874'),
('Ana Grabier', '809-187-4257'),
('Lucia Mendez', '809-413-9867'),
('Luis Rodriguez', '809-201-3344'),
('Pedro Martinez', '809-222-8899'),
('Miguel Santos', '809-555-1122'),
('Fernando Lopez', '809-404-7788'),
('Jose Ramirez', '809-300-9191'),
('Daniel Gomez', '809-767-1212');

INSERT INTO turnos (cliente_id, empleado_id, servicio_id, fecha_hora, estado) VALUES
(1, 1, 1, '2026-04-26 09:00:00', 'Confirmado'),
(2, 2, 4, '2026-04-26 10:00:00', 'Pendiente'),
(3, 3, 2, '2026-04-26 11:00:00', 'Confirmado'),
(4, 4, 6, '2026-04-26 12:00:00', 'Pendiente'),
(5, 1, 5, '2026-04-27 09:30:00', 'Confirmado'),
(6, 2, 3, '2026-04-27 10:30:00', 'Confirmado');

BEGIN;

INSERT INTO turnos (cliente_id, empleado_id, servicio_id, fecha_hora, estado)
VALUES (7, 3, 2, '2026-04-27 11:30:00', 'Pendiente');

COMMIT;

SELECT
    t.fecha_hora AS "Fecha y Hora",
    c.nombre AS "Cliente",
    s.nombre AS "Servicio",
    e.nombre AS "Atendido Por", 
    t.estado AS "Estado"
FROM turnos t
JOIN clientes c ON c.id = t.cliente_id
JOIN servicios s ON s.id = t.servicio_id
JOIN empleados e ON e.id = t.empleado_id
ORDER BY t.fecha_hora;

SELECT *FROM turnos WHERE fecha_hora::date = CURRENT_DATE;

SELECT *FROM servicios WHERE precio > 500;


CREATE TABLE agenda_citas (
    id SERIAL PRIMARY KEY,
    nombre_cliente VARCHAR(100) NOT NULL,
    telefono_cliente VARCHAR(20) NOT NULL,
    empleado_id INTEGER NOT NULL REFERENCES empleados(id),
    servicio_id INTEGER NOT NULL REFERENCES servicios(id),
    fecha DATE NOT NULL,
    hora TIME NOT NULL,
    creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);



CREATE INDEX idx_agenda_fecha ON agenda_citas(fecha);
CREATE INDEX idx_agenda_hora ON agenda_citas(hora);
CREATE INDEX idx_agenda_empleado ON agenda_citas(empleado_id);
CREATE INDEX idx_agenda_servicio ON agenda_citas(servicio_id);
CREATE INDEX idx_agenda_telefono ON agenda_citas(telefono_cliente);






CREATE OR REPLACE FUNCTION confirmar_cita(p_agenda_id INTEGER)
RETURNS VOID AS $$
DECLARE
    v_cliente_id INTEGER;
    v_fecha_hora TIMESTAMP;
BEGIN
    
    SELECT id INTO v_cliente_id
    FROM clientes
    WHERE telefono = (SELECT telefono_cliente FROM agenda_citas WHERE id = p_agenda_id);

    IF v_cliente_id IS NULL THEN
        INSERT INTO clientes (nombre, telefono)
        SELECT nombre_cliente, telefono_cliente
        FROM agenda_citas
        WHERE id = p_agenda_id
        RETURNING id INTO v_cliente_id;
    END IF;

    SELECT (fecha + hora) INTO v_fecha_hora
    FROM agenda_citas
    WHERE id = p_agenda_id;

    
    INSERT INTO turnos (cliente_id, empleado_id, servicio_id, fecha_hora, estado)
    SELECT
        v_cliente_id,
        empleado_id,
        servicio_id,
        v_fecha_hora,
        'Confirmado'
    FROM agenda_citas
    WHERE id = p_agenda_id;
END;
$$ LANGUAGE plpgsql;





INSERT INTO agenda_citas (
    nombre_cliente,
    telefono_cliente,
    empleado_id,
    servicio_id,
    fecha,
    hora
) VALUES (
    'roberto angel',
    '809-505-7892',
    2,
    4,
    '2026-04-30',
    '11:30'
);


SELECT confirmar_cita(1);


CREATE VIEW vista_agenda_completa AS
SELECT
    a.fecha,
    a.hora,
    a.nombre_cliente AS cliente,
    a.telefono_cliente AS telefono,
    s.nombre AS servicio,
    e.nombre AS empleado
FROM agenda_citas a
JOIN servicios s ON s.id = a.servicio_id
JOIN empleados e ON e.id = a.empleado_id
ORDER BY a.fecha, a.hora;


SELECT * FROM vista_agenda_completa;



BEGIN;

INSERT INTO turnos (cliente_id, empleado_id, servicio_id, fecha_hora, estado)
VALUES (1, 1, 2, '2026-06-01 10:00:00', 'Confirmado');

COMMIT;


EXPLAIN ANALYZE
SELECT
    t.fecha_hora,
    c.nombre,
    s.nombre,
    e.nombre
FROM turnos t
JOIN clientes c ON c.id = t.cliente_id
JOIN servicios s ON s.id = t.servicio_id
JOIN empleados e ON e.id = t.empleado_id
WHERE t.fecha_hora >= CURRENT_DATE;


CREATE OR REPLACE FUNCTION fn_crear_turno_desde_agenda()
RETURNS TRIGGER AS $$
DECLARE
    v_cliente_id INTEGER;
BEGIN
    SELECT id INTO v_cliente_id
    FROM clientes
    WHERE telefono = NEW.telefono_cliente;

    IF v_cliente_id IS NULL THEN
        INSERT INTO clientes (nombre, telefono)
        VALUES (NEW.nombre_cliente, NEW.telefono_cliente)
        RETURNING id INTO v_cliente_id;
    END IF;

    INSERT INTO turnos (
        cliente_id,
        empleado_id,
        servicio_id,
        fecha_hora,
        estado
    )
    VALUES (
        v_cliente_id,
        NEW.empleado_id,
        NEW.servicio_id,
        NEW.fecha + NEW.hora,
        'Confirmado'
    );

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_agenda_a_turnos
AFTER INSERT ON agenda_citas
FOR EACH ROW
EXECUTE FUNCTION fn_crear_turno_desde_agenda();


CREATE EXTENSION postgres_fdw;


CREATE SERVER miberberia
FOREIGN DATA WRAPPER postgres_fdw
OPTIONS (
    host 'localhost',
    dbname 'postgres',
    port '5432'
);


CREATE USER MAPPING FOR CURRENT_USER
SERVER miberberia
OPTIONS (
    user 'postgres',
    password 'root'
);


CREATE SERVER miberberia_server
FOREIGN DATA WRAPPER postgres_fdw
OPTIONS (
    host 'localhost',
    dbname 'miberberia',
    port '5432'
);
``


SELECT extname
FROM pg_extension
WHERE extname = 'postgres_fdw';


SELECT srvname, srvoptions
FROM pg_foreign_server;


SELECT usename, srvname
FROM pg_user_mappings;

SELECT foreign_table_name
FROM information_schema.foreign_tables;


SELECT * FROM clientes;


SELECT
    t.fecha_hora,
    c.nombre AS cliente,
    s.nombre AS servicio,
    e.nombre AS empleado
FROM turnos t
JOIN clientes c ON c.id = t.cliente_id
JOIN servicios s ON s.id = t.servicio_id
JOIN empleados e ON e.id = t.empleado_id
ORDER BY t.fecha_hora;


EXPLAIN ANALYZE
SELECT *
FROM turnos
WHERE fecha_hora >= CURRENT_DATE;



EXPLAIN (ANALYZE, VERBOSE)
SELECT COUNT(*)
FROM turnos t
JOIN clientes c ON c.id = t.cliente_id;


BEGIN;

INSERT INTO turnos (cliente_id, empleado_id, servicio_id, fecha_hora, estado)
VALUES (1, 1, 1, '2026-06-10 10:00:00', 'Confirmado');

ROLLBACK;




