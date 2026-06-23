create database rrhh;

USE rrhh;

SET SQL_SAFE_UPDATES = 0;

CREATE TABLE IF NOT EXISTS empleados(
id BIGINT AUTO_INCREMENT PRIMARY KEY,
nombre VARCHAR(15) NOT NULL,
apellido VARCHAR(15) NOT NULL,
genero VARCHAR(1) NOT NULL,
fechanacimiento DATE NOT NULL,
fechacontratacion DATE NOT NULL
);

CREATE TABLE IF NOT EXISTS departamentos 
(
id BIGINT AUTO_INCREMENT PRIMARY KEY,
nombre VARCHAR(15) NOT NULL
);

CREATE TABLE IF NOT EXISTS cargos
(
id BIGINT AUTO_INCREMENT PRIMARY KEY,
nombre VARCHAR(15) NOT NULL
);

CREATE TABLE IF NOT EXISTS salarios
(
id BIGINT AUTO_INCREMENT PRIMARY KEY,
monto DOUBLE NOT NULL
);

CREATE TABLE IF NOT EXISTS trabaja
(
empleado_id BIGINT,
fecha_inicio DATE,
fecha_finalizacion DATE DEFAULT '9999-12-31',
departamento_id BIGINT,
PRIMARY KEY (empleado_id, fecha_inicio, departamento_id),
FOREIGN KEY (empleado_id) REFERENCES empleados(id),
FOREIGN KEY (departamento_id) REFERENCES departamentos(id)
);

CREATE TABLE IF NOT EXISTS es_gerente
(
empleado_id BIGINT,
fecha_inicio DATE,
fecha_finalizacion DATE DEFAULT '9999-12-31',
departamento_id BIGINT,
PRIMARY KEY (empleado_id, fecha_inicio, departamento_id),
FOREIGN KEY (empleado_id) REFERENCES empleados(id),
FOREIGN KEY (departamento_id) REFERENCES departamentos(id)
);

CREATE TABLE IF NOT EXISTS tiene
(
empleado_id BIGINT,
fecha_inicio DATE,
fecha_finalizacion DATE DEFAULT '9999-12-31',
salario_id BIGINT,
PRIMARY KEY (empleado_id, fecha_inicio, salario_id),
FOREIGN KEY (empleado_id) REFERENCES empleados(id),
FOREIGN KEY (salario_id) REFERENCES salarios(id)
);

CREATE TABLE IF NOT EXISTS ocupa_cargo
(
empleado_id BIGINT,
fecha_inicio DATE,
fecha_finalizacion DATE DEFAULT '9999-12-31',
cargo_id BIGINT,
PRIMARY KEY (empleado_id, fecha_inicio, cargo_id),
FOREIGN KEY (empleado_id) REFERENCES empleados(id),
FOREIGN KEY (cargo_id) REFERENCES cargos(id)
);

-- Restricciones de fechas para asignar un empleado a un departamento
-- No puede estar asignado a dos departamento en el mismo período de tiempo

DROP TRIGGER IF EXISTS asignar_empleado_departamento;

DELIMITER $$

CREATE TRIGGER asignar_empleado_departamento 
BEFORE INSERT ON trabaja
FOR EACH ROW
BEGIN
	IF NEW.fecha_finalizacion < NEW.fecha_inicio THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'fecha_finalizacion no puede ser menor que fecha_inicio';
	END IF;
    
	IF EXISTS (
		SELECT *
		FROM trabaja t
		WHERE t.empleado_id = NEW.empleado_id
			AND NEW.fecha_finalizacion >= t.fecha_inicio
			AND t.fecha_finalizacion >= NEW.fecha_inicio
		) THEN
			SIGNAL SQLSTATE '45000'
				SET MESSAGE_TEXT = 'El empleado ya está asignado a un departamento en el mismo período.';
	END IF;
END$$

DELIMITER ;

DROP TRIGGER IF EXISTS editar_empleado_departamento;

DELIMITER $$

CREATE TRIGGER editar_empleado_departamento
BEFORE UPDATE ON trabaja
FOR EACH ROW
BEGIN
	IF NEW.fecha_finalizacion < NEW.fecha_inicio THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'fecha_finalizacion no puede ser menor que fecha_inicio';
	END IF;
    
	IF EXISTS (
    SELECT *
    FROM trabaja t
    WHERE t.empleado_id = NEW.empleado_id

    AND NOT (
		t.empleado_id = OLD.empleado_id
        AND t.fecha_inicio = OLD.fecha_inicio
        AND t.departamento_id = OLD.departamento_id
    )

    AND NEW.fecha_finalizacion >= t.fecha_inicio
    AND t.fecha_finalizacion >= NEW.fecha_inicio
    ) THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'El empleado ya está asignado a un departamento en el mismo período.';
	END IF;
END$$

DELIMITER ; 

-- Restricciones de fechas para asignarle el salario a un empleado
-- No puede haber solapamiento en las fechas de vigencia de los salarios

DROP TRIGGER IF EXISTS asignar_salarios;

DELIMITER $$

CREATE TRIGGER asignar_salarios
BEFORE INSERT ON tiene
FOR EACH ROW
BEGIN
	IF NEW.fecha_finalizacion < NEW.fecha_inicio THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'fecha_finalizacion no puede ser menor que fecha_inicio';
	END IF;
    
    IF EXISTS (
		SELECT *
		FROM tiene t
		WHERE t.empleado_id = NEW.empleado_id
			AND NEW.fecha_finalizacion >= t.fecha_inicio
			AND t.fecha_finalizacion >= NEW.fecha_inicio
		) THEN
			SIGNAL SQLSTATE '45000'
				SET MESSAGE_TEXT = 'El empleado ya tiene asignado un salario en el mismo período.';
	END IF;
END$$

DELIMITER ;

DROP TRIGGER IF EXISTS actualizar_salarios;

DELIMITER $$

CREATE TRIGGER actualizar_salarios
BEFORE UPDATE ON tiene
FOR EACH ROW
BEGIN
	IF NEW.fecha_finalizacion < NEW.fecha_inicio THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'fecha_finalizacion no puede ser menor que fecha_inicio';
	END IF;
    
	IF EXISTS (
    SELECT *
    FROM tiene t
    WHERE t.empleado_id = NEW.empleado_id

    AND NOT (
		t.empleado_id = OLD.empleado_id
        AND t.fecha_inicio = OLD.fecha_inicio
        AND t.salario_id = OLD.salario_id
    )

    AND NEW.fecha_finalizacion >= t.fecha_inicio
    AND t.fecha_finalizacion >= NEW.fecha_inicio
    ) THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'El empleado ya tiene asignado un salario en el mismo período.';
	END IF;
    
END$$

DELIMITER ;

-- Zona salario_actual

ALTER TABLE empleados ADD COLUMN salario_actual DOUBLE;

UPDATE empleados e SET 
	salario_actual = (SELECT s.monto
						FROM salarios s JOIN tiene t ON s.id = t.salario_id
                        WHERE t.empleado_id = e.id 
                        AND CURDATE() BETWEEN t.fecha_inicio AND t.fecha_finalizacion );

DROP TRIGGER IF EXISTS insertar_salario_actual;

CREATE TRIGGER insertar_salario_actual
AFTER INSERT ON tiene
FOR EACH ROW
UPDATE empleados e SET 
	salario_actual = (SELECT monto FROM salarios s WHERE NEW.salario_id = s.id)
WHERE e.id = NEW.empleado_id;

DROP TRIGGER IF EXISTS actualizar_salario_actual;

CREATE TRIGGER actualizar_salario_actual
AFTER UPDATE ON tiene
FOR EACH ROW
UPDATE empleados e SET
	salario_actual = (SELECT monto FROM salarios s WHERE NEW.salario_id = s.id)
	WHERE e.id = NEW.empleado_id;

-- Restricción un empleado puede ser gerente de un departamento a la vez

DROP TRIGGER IF EXISTS asignar_gerente;

DELIMITER $$ 

CREATE TRIGGER asignar_gerente
BEFORE INSERT ON es_gerente
FOR EACH ROW
BEGIN
	IF NEW.fecha_finalizacion < NEW.fecha_inicio THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'fecha_finalizacion no puede ser menor que fecha_inicio';
	END IF;
    
	IF EXISTS (
		SELECT *
		FROM es_gerente e
		WHERE e.empleado_id = NEW.empleado_id
			AND NEW.fecha_finalizacion >= e.fecha_inicio
			AND e.fecha_finalizacion >= NEW.fecha_inicio
		) THEN
			SIGNAL SQLSTATE '45000'
				SET MESSAGE_TEXT = 'El empleado ya es gerente de un departamento.';
	END IF;
END$$

DELIMITER ;

DROP TRIGGER IF EXISTS actualizar_gerente;

DELIMITER $$

CREATE TRIGGER actualizar_gerente
BEFORE UPDATE ON es_gerente
FOR EACH ROW
BEGIN
	IF NEW.fecha_finalizacion < NEW.fecha_inicio THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'fecha_finalizacion no puede ser menor que fecha_inicio';
	END IF;
    
	IF EXISTS (
    SELECT *
    FROM es_gerente e
    WHERE e.empleado_id = NEW.empleado_id 

    AND NOT (
		e.empleado_id = OLD.empleado_id
        AND e.fecha_inicio = OLD.fecha_inicio
        AND e.departamento_id = OLD.departamento_id
    )

    AND NEW.fecha_finalizacion >= e.fecha_inicio
    AND e.fecha_finalizacion >= NEW.fecha_inicio
    ) THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'El empleado ya es gerente de un departamento.';
	END IF;
END$$

DELIMITER ; 

-- INSERTAR DATOS

INSERT INTO empleados (nombre, apellido, genero, fechanacimiento, fechacontratacion) VALUES 
('Ana', 'Lopez', 'F', '1988-03-10', '2015-02-01'), 
('Bruno', 'Perez', 'M', '1990-07-22', '2016-03-15'), 
('Carla', 'Diaz', 'F', '1985-11-05', '2018-09-01'), 
('Diego', 'Ruiz', 'M', '1992-01-30', '2020-01-10'), 
('Elena', 'Soto', 'F', '1995-12-12', '2021-06-20'); 

INSERT INTO departamentos (nombre) VALUES 
('Ventas'), 
('IT'), 
('RRHH'); 

INSERT INTO cargos (nombre) VALUES 
('Analista'), 
('Senior'), 
('Gerente'); 

INSERT INTO salarios (monto) VALUES 
(400000), 
(550000), 
(700000), 
(900000); 

INSERT INTO trabaja (empleado_id, fecha_inicio, fecha_finalizacion, departamento_id) VALUES 
(1, '2015-02-01', '2018-12-31', 1), 
(1, '2019-01-01', '9999-12-31', 2), 
(2, '2016-03-15', '2019-06-30', 1), 
(2, '2019-07-01', '9999-12-31', 3), 
(3, '2018-09-01', '2021-12-31', 2), 
(3, '2022-01-01', '9999-12-31', 1), 
(4, '2020-01-10', '2021-12-31', 2), 
(4, '2022-01-01', '9999-12-31', 1), 
(5, '2021-06-20', '2022-12-31', 3), 
(5, '2023-01-01', '9999-12-31', 2); 

INSERT INTO ocupa_cargo (empleado_id, fecha_inicio, fecha_finalizacion, cargo_id) VALUES 
(1, '2015-02-01', '2018-12-31', 1), 
(1, '2019-01-01', '2021-12-31', 2), 
(1, '2022-01-01', '9999-12-31', 3), 
(2, '2016-03-15', '2020-12-31', 1), 
(2, '2021-01-01', '9999-12-31', 2), 
(3, '2018-09-01', '9999-12-31', 1); 

INSERT INTO tiene (empleado_id, fecha_inicio, fecha_finalizacion, salario_id) VALUES 
(1, '2015-02-01', '2017-12-31', 1), 
(1, '2018-01-01', '9999-12-31', 2), 
(2, '2016-03-15', '2018-12-31', 1), 
(2, '2019-01-01', '9999-12-31', 3), 
(3, '2018-09-01', '2020-12-31', 2), 
(3, '2021-01-01', '9999-12-31', 3), 
(4, '2020-01-10', '2021-12-31', 1), 
(4, '2022-01-01', '9999-12-31', 2), 
(5, '2021-06-20', '2022-12-31', 2), 
(5, '2023-01-01', '9999-12-31', 4); 

INSERT INTO es_gerente (empleado_id, fecha_inicio, fecha_finalizacion, departamento_id) VALUES 
(1, '2022-01-01', '9999-12-31', 2), 
(2, '2021-01-01', '9999-12-31', 3), 
(4, '2023-01-01', '9999-12-31', 1);

-- VISTAS

CREATE VIEW empleados_por_departamento AS
SELECT d.id, d.nombre, COUNT(t.empleado_id) AS 'cantidad empleados'
FROM departamentos d JOIN trabaja t ON d.id = t.departamento_id
WHERE t.fecha_finalizacion = '9999-12-31'
GROUP BY d.id, d.nombre;

CREATE VIEW historial_salarios AS
SELECT e.id AS id_empleado, t.fecha_inicio, t.fecha_finalizacion, s.monto
FROM empleados e JOIN tiene t ON e.id = t.empleado_id JOIN salarios s ON t.salario_id = s.id
ORDER BY t.fecha_inicio DESC;

CREATE VIEW historial_gerentes AS
SELECT e.id, e.nombre, g.departamento_id, g.fecha_inicio, g.fecha_finalizacion
FROM empleados e JOIN es_gerente g ON e.id = g.empleado_id;

CREATE VIEW empleados_situacion_actual AS
SELECT e.id, e.nombre, e.apellido, c.nombre AS cargo, s.monto AS salario, d.nombre AS departamento
FROM empleados e JOIN ocupa_cargo oc ON e.id = oc.empleado_id JOIN cargos c ON oc.cargo_id = c.id JOIN tiene t ON e.id = t.empleado_id JOIN salarios s ON t.salario_id = s.id JOIN trabaja tr ON e.id = tr.empleado_id JOIN departamentos d ON tr.departamento_id = d.id
WHERE oc.fecha_finalizacion = '9999-12-31' AND t.fecha_finalizacion = '9999-12-31' AND tr.fecha_finalizacion = '9999-12-31';

CREATE VIEW departamentos_situacion_actual AS
SELECT d.id, d.nombre, COUNT(tr.empleado_id) AS cantidad_empleados, SUM(s.monto) AS total_salarios, AVG(s.monto) AS promedio_salarios
FROM departamentos d JOIN trabaja tr ON d.id = tr.departamento_id JOIN tiene t ON tr.empleado_id = t.empleado_id JOIN salarios s ON s.id = t.salario_id
WHERE tr.fecha_finalizacion = '9999-12-31' AND t.fecha_finalizacion = '9999-12-31'
GROUP BY d.id, d.nombre;

-- PROCEDIMIENTOS

DROP PROCEDURE IF EXISTS asignar_empleado_departamento;
DELIMITER $$

CREATE PROCEDURE asignar_empleado_departamento(
  IN p_empleado_id BIGINT,
  IN p_departamento_id BIGINT,
  IN p_fecha_inicio DATE,
  IN p_fecha_fin DATE,
  IN p_es_gerente BOOLEAN
)
BEGIN
  DECLARE v_fin DATE;

  IF p_fecha_fin IS NULL THEN
    SET v_fin = '9999-12-31';
  ELSE
    SET v_fin = p_fecha_fin;
  END IF;

  IF v_fin < p_fecha_inicio THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'fecha_finalizacion no puede ser menor que fecha_inicio';
  END IF;

  START TRANSACTION;

  IF EXISTS (
    SELECT 1
    FROM trabaja t
    WHERE t.empleado_id = p_empleado_id
      AND v_fin >= t.fecha_inicio
      AND t.fecha_finalizacion >= p_fecha_inicio
  ) THEN
    ROLLBACK;
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'El empleado ya está asignado a un departamento en el mismo período.';
  END IF;

  IF p_es_gerente THEN
    IF EXISTS (
      SELECT 1
      FROM es_gerente g
      WHERE g.empleado_id = p_empleado_id
        AND v_fin >= g.fecha_inicio
        AND g.fecha_finalizacion >= p_fecha_inicio
    ) THEN
      ROLLBACK;
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El empleado ya es gerente de otro departamento en el mismo período.';
    END IF;
  END IF;

  INSERT INTO trabaja (empleado_id, fecha_inicio, fecha_finalizacion, departamento_id)
  VALUES (p_empleado_id, p_fecha_inicio, v_fin, p_departamento_id);

  IF p_es_gerente THEN
    INSERT INTO es_gerente (empleado_id, fecha_inicio, fecha_finalizacion, departamento_id)
    VALUES (p_empleado_id, p_fecha_inicio, v_fin, p_departamento_id);
  END IF;

  COMMIT;
END$$

DELIMITER ;

DROP PROCEDURE IF EXISTS registrar_cambio_salario;
DELIMITER $$

CREATE PROCEDURE registrar_cambio_salario (
    IN p_empleado_id BIGINT,
    IN p_salario_id BIGINT,
    IN p_fecha_inicio DATE,
    IN p_fecha_fin DATE
)
BEGIN
    IF p_fecha_fin IS NULL THEN
        SET p_fecha_fin = '9999-12-31';
    END IF;

    INSERT INTO tiene (empleado_id, salario_id, fecha_inicio, fecha_finalizacion)
    VALUES (p_empleado_id, p_salario_id, p_fecha_inicio, p_fecha_fin);
END$$

DELIMITER ;

ALTER TABLE empleados
ADD COLUMN fecha_baja DATE NULL;

DROP PROCEDURE IF EXISTS nombrar_gerente;
DELIMITER $$

CREATE PROCEDURE nombrar_gerente (
    IN p_empleado_id BIGINT,
    IN p_departamento_id BIGINT,
    IN p_fecha_inicio DATE,
    IN p_fecha_fin DATE
)
BEGIN
    IF p_fecha_fin IS NULL THEN
        SET p_fecha_fin = '9999-12-31';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM empleados e
        WHERE e.id = p_empleado_id
          AND e.fechacontratacion <= p_fecha_inicio
          AND (
                e.fecha_baja IS NULL
             OR e.fecha_baja >= p_fecha_fin
          )
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El empleado no está activo durante todo el período de la gerencia.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM trabaja t
        WHERE t.empleado_id = p_empleado_id
          AND t.departamento_id = p_departamento_id
          AND t.fecha_inicio <= p_fecha_inicio
          AND t.fecha_finalizacion >= p_fecha_fin
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El empleado no está asignado al departamento durante todo el período de gerencia.';
    END IF;

    INSERT INTO es_gerente (empleado_id, fecha_inicio, fecha_finalizacion, departamento_id)
    VALUES (p_empleado_id, p_fecha_inicio, p_fecha_fin, p_departamento_id);
END$$

DELIMITER ;

DROP PROCEDURE IF EXISTS dar_baja_empleado;
DELIMITER $$

CREATE PROCEDURE dar_baja_empleado (
    IN p_empleado_id BIGINT,
    IN p_fecha_baja DATE
)
BEGIN
    DECLARE v_fecha_contratacion DATE;
    DECLARE v_fecha_baja_actual DATE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT e.fechacontratacion, e.fecha_baja
      INTO v_fecha_contratacion, v_fecha_baja_actual
    FROM empleados e
    WHERE e.id = p_empleado_id
    FOR UPDATE;

    IF v_fecha_contratacion IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El empleado no existe.';
    END IF;

    IF p_fecha_baja < v_fecha_contratacion THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La fecha de baja no puede ser anterior a la fecha de contratación.';
    END IF;

    IF v_fecha_baja_actual IS NOT NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El empleado ya está dado de baja.';
    END IF;

    UPDATE empleados
    SET fecha_baja = p_fecha_baja
    WHERE id = p_empleado_id;

    UPDATE trabaja
    SET fecha_finalizacion = p_fecha_baja
    WHERE empleado_id = p_empleado_id
      AND fecha_inicio <= p_fecha_baja
      AND fecha_finalizacion > p_fecha_baja;

    UPDATE tiene
    SET fecha_finalizacion = p_fecha_baja
    WHERE empleado_id = p_empleado_id
      AND fecha_inicio <= p_fecha_baja
      AND fecha_finalizacion > p_fecha_baja;

    UPDATE ocupa_cargo
    SET fecha_finalizacion = p_fecha_baja
    WHERE empleado_id = p_empleado_id
      AND fecha_inicio <= p_fecha_baja
      AND fecha_finalizacion > p_fecha_baja;

	UPDATE es_gerente
	SET fecha_finalizacion = p_fecha_baja
	WHERE empleado_id = p_empleado_id
	  AND fecha_inicio <= p_fecha_baja
	  AND fecha_finalizacion > p_fecha_baja;

    COMMIT;
END$$

DELIMITER ;

-- ZONA extra lógica de negocio

CREATE TABLE bonificaciones (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  empleado_id BIGINT NOT NULL,
  fecha DATE NOT NULL,
  monto DOUBLE NOT NULL,
  FOREIGN KEY (empleado_id) REFERENCES empleados(id)
);

DROP TRIGGER IF EXISTS bonificar_por_gerencia;
DELIMITER $$

CREATE TRIGGER bonificar_por_gerencia
AFTER UPDATE ON es_gerente
FOR EACH ROW
BEGIN
	DECLARE bono DOUBLE;
    
    SELECT salario_actual
    INTO bono
    FROM empleados
    WHERE id = NEW.empleado_id;
    
    SET bono = bono * 0.2;
    
  IF OLD.fecha_finalizacion = '9999-12-31' AND NEW.fecha_finalizacion <> '9999-12-31' THEN

IF DATEDIFF(NEW.fecha_finalizacion, NEW.fecha_inicio) >= 730 THEN

	INSERT INTO bonificaciones (empleado_id, fecha, monto)
	VALUES (NEW.empleado_id, CURDATE(), bono);

    END IF;
  END IF;
END$$

DELIMITER ;

-- USUARIOS

CREATE USER IF NOT EXISTS 'rrhh_consulta'@'localhost' IDENTIFIED BY '1234';
CREATE USER IF NOT EXISTS 'rrhh_admin'@'localhost' IDENTIFIED BY '1234';

-- Permisos de solo lectura sobre vistas y consultas
GRANT SELECT ON rrhh.empleados_por_departamento TO 'rrhh_consulta'@'localhost';
GRANT SELECT ON rrhh.historial_salarios TO 'rrhh_consulta'@'localhost';
GRANT SELECT ON rrhh.historial_gerentes TO 'rrhh_consulta'@'localhost';
GRANT SELECT ON rrhh.empleados_situacion_actual TO 'rrhh_consulta'@'localhost';
GRANT SELECT ON rrhh.departamentos_situacion_actual TO 'rrhh_consulta'@'localhost';

-- Admin: ejecutar procedures + modificar tablas
GRANT EXECUTE ON PROCEDURE rrhh.asignar_empleado_departamento TO 'rrhh_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE rrhh.registrar_cambio_salario TO 'rrhh_admin'@'localhost';
GRANT EXECUTE ON PROCEDURE rrhh.nombrar_gerente TO 'rrhh_admin'@'localhost';

GRANT SELECT, INSERT, UPDATE, DELETE ON rrhh.* TO 'rrhh_admin'@'localhost';

FLUSH PRIVILEGES;