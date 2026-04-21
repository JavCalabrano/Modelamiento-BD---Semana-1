-- Caso 1 - falta crear la tabla y asignarle toda la consulta hecha para llenarla de datos
CREATE TABLE RECAUDACION_BONOS_MEDICOS AS
SELECT 
    TO_CHAR(m.rut_med, '09g999g999') || '-' || m.dv_run AS "RUT_MÉDICO",
    UPPER(m.pnombre || ' ' || m.apaterno || ' ' || m.amaterno) AS "NOMBRE MÉDICO",
    LPAD(('$' || (TO_CHAR(NVL(SUM(b.costo), 0), 'FM999g999'))), 15) AS "TOTAL_RECAUDADO",
    LPAD(INITCAP(un.nombre), 35) AS "UNIDAD_MÉDICA"
FROM medico m
INNER JOIN bono_consulta b ON m.rut_med = b.rut_med
INNER JOIN unidad_consulta un ON un.uni_id = m.uni_id
WHERE b.fecha_bono < TRUNC(SYSDATE, 'YYYY') -- define menor que año actual
    AND b.fecha_bono >= TRUNC(ADD_MONTHS(SYSDATE, -12), 'YYYY') --  resta un año del actual 
    AND m.car_id NOT IN (100, 500, 600) 
GROUP BY m.rut_med, m.dv_run, m.pnombre, m.apaterno, m.amaterno, un.nombre
ORDER BY SUM(b.costo) ASC;

SELECT * FROM RECAUDACION_BONOS_MEDICOS 


-- Caso 2 

SELECT
    UPPER(esp.nombre) AS "ESPECIALIDAD MEDICA", 
    COUNT(esp.esp_id) AS "CANTIDAD BONOS",
    LPAD('$' || TO_CHAR(SUM(b.costo), 'FM999g999'), 15)  AS "MONTO PERDIDA",
    TO_CHAR(MIN(b.fecha_bono), 'dd-mm-yyyy') AS "FECHA BONO",   
    CASE WHEN MIN(b.fecha_bono) >= TRUNC(ADD_MONTHS(SYSDATE, -12), 'YYYY') THEN 'COBRABLE'
        ELSE 'INCOBRABLE' END AS "ESTADO DE COBRO"
FROM bono_consulta b
INNER JOIN especialidad_medica esp ON b.esp_id = esp.esp_id
WHERE b.id_bono IN (
    SELECT id_bono from bono_consulta
        MINUS
    SELECT id_bono FROM pagos)
GROUP BY esp.esp_id, esp.nombre
ORDER BY "CANTIDAD BONOS" ASC, "MONTO PERDIDA" DESC;

-- CASO 3

DROP TABLE CANT_BONOS_PACIENTES_ANNIO


INSERT INTO CANT_BONOS_PACIENTES_ANNIO (ANNIO_CALCULO, PAC_RUN, DV_RUN, EDAD, CANTIDAD_BONOS, MONTO_TOTAL_BONOS, SISTEMA_SALUD)
SELECT
    TO_CHAR(TRUNC(ADD_MONTHS(SYSDATE, -12), 'YYYY'), 'YYYY'),
    pac.pac_run,
    pac.dv_run,
    TRUNC((SYSDATE - pac.fecha_nacimiento) / 365),
    COUNT(b.costo),
    SUM(b.costo),
    UPPER(sis.descripcion)
FROM paciente pac
FULL OUTER JOIN bono_consulta b ON b.pac_run = pac.pac_run
LEFT JOIN salud sal ON sal.sal_id = pac.sal_id
INNER JOIN sistema_salud sis ON sis.tipo_sal_id = sal.tipo_sal_id
WHERE TRUNC(b.fecha_bono, 'YYYY') = TRUNC(ADD_MONTHS(SYSDATE, -12), 'YYYY')
GROUP BY pac.pac_run, pac.dv_run, pac.fecha_nacimiento, pac.sal_id, sal.tipo_sal_id, sis.descripcion
HAVING COUNT(*) < (SELECT COUNT(*) / COUNT(DISTINCT pac_run) FROM bono_consulta)
ORDER BY COUNT(b.costo) ASC, TRUNC((SYSDATE - pac.fecha_nacimiento) / 365) DESC;


