USE rrhh;

-- VISTAS

SELECT * FROM departamentos_situacion_actual;

SELECT * FROM empleados_por_departamento;

SELECT * FROM empleados_situacion_actual;

SELECT * FROM historial_gerentes;

SELECT * FROM historial_salarios;

-- TRIGGERS

-- Trigger 'asignar_empleado_departamento'
SELECT * FROM trabaja; -- Empleado 1 trabaja actualmente en departamento 2.

INSERT INTO trabaja (empleado_id, fecha_inicio, fecha_finalizacion, departamento_id)
  VALUES (1, '2025-12-15', '9999-12-31', 3);

UPDATE trabaja SET fecha_finalizacion = '2025-12-14' 
	WHERE empleado_id = 1
 		AND fecha_finalizacion = '9999-12-31';
        
-- Trigger 'asignar_salario' / 'insertar_salario_actual'

SELECT * FROM empleados;

INSERT INTO tiene (empleado_id, fecha_inicio, fecha_finalizacion, salario_id)
	VALUES (1, '2025-12-15', '9999-12-31', 3);

UPDATE tiene SET fecha_finalizacion =  '2025-12-14'
	WHERE empleado_id = 1 
		AND fecha_finalizacion = '9999-12-31';
        
-- Trigger 'bonificar_por_gerencia'
SELECT * FROM es_gerente WHERE empleado_id = 4;
SELECT * FROM bonificaciones;

UPDATE es_gerente SET fecha_finalizacion = '2025-12-14' 
	WHERE empleado_id = 4
 		AND fecha_finalizacion = '9999-12-31';
        
-- PROCEDIMIENTOS

-- 'asignar_empleado_departamento(empleado_id, departamento_id, f_inicio, f_finalizacion, es_gerente)'

SELECT * FROM trabaja; -- Empleado 2 trabaja actualmente en departamento 3.
SELECT * FROM es_gerente; -- Es gerente del departamento 3.

CALL asignar_empleado_departamento(2, 1, '2025-12-15', '9999-12-31', false);
CALL asignar_empleado_departamento(2, 1, '2025-12-16', '9999-12-31', true);


UPDATE trabaja SET fecha_finalizacion = '2025-12-14' 
	WHERE empleado_id = 2
 		AND fecha_finalizacion = '9999-12-31';
        
UPDATE es_gerente SET fecha_finalizacion = '2025-12-15' 
	WHERE empleado_id = 2
 		AND fecha_finalizacion = '9999-12-31';
        
-- 'dar_baja_empleado(empleado_id, fecha_baja)'

SELECT * FROM empleados WHERE id = 3;

SELECT  -- agregar vista?
	e.id,
    e.nombre,
    e.fecha_baja,
    (SELECT MAX(t.fecha_finalizacion)
     FROM tiene t
     WHERE t.empleado_id = e.id) AS ultima_fecha_salario,
    (SELECT MAX(tr.fecha_finalizacion)
     FROM trabaja tr
     WHERE tr.empleado_id = e.id) AS ultima_fecha_trabajo,
    (SELECT MAX(o.fecha_finalizacion)
     FROM ocupa_cargo o
     WHERE o.empleado_id = e.id) AS ultima_fecha_cargo
FROM empleados e
WHERE e.id = 3;

CALL dar_baja_empleado(3, '2025-12-15');

-- 'nombrar_gerente(empleado_id, departamento_id, f_inicio, f_finalizacion)'

SELECT * FROM es_gerente;
SELECT * FROM trabaja WHERE empleado_id = 5;

CALL nombrar_gerente(5, 2, '2024-01-01', '9999-12-31');

-- 'registrar_cambio_salario(empleado_id, salario_if, f_inicio, f_finalizacion)'

SELECT * FROM tiene WHERE empleado_id = 2;

CALL registrar_cambio_salario(2, 2, '2025-12-15', '9999-12-31');

UPDATE tiene SET fecha_finalizacion =  '2025-12-14'
	WHERE empleado_id = 2 
		AND fecha_finalizacion = '9999-12-31';


DROP database rrhh;