-- ============================================================================
-- CREACIÓN DEL ESQUEMA Y TABLAS
-- ============================================================================

CREATE DATABASE ControlAsistencia;

USE ControlAsistencia;

CREATE TABLE Empleados (
    id_empleado INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL
);

CREATE TABLE CentrosTrabajo (
    id_centro INT AUTO_INCREMENT PRIMARY KEY,
    nombre_centro VARCHAR(100) NOT NULL,
    encargado VARCHAR(100) NOT NULL
);

-- Registro para ver cuantas horas debe trabajar cada empleado en un centro y en que fecha

CREATE TABLE Planificaciones (
    id_planificacion INT AUTO_INCREMENT PRIMARY KEY,
    id_empleado INT NOT NULL,
    id_centro INT NOT NULL,
    fecha DATE NOT NULL,
    horas_planificadas DECIMAL(5,2) NOT NULL,
    FOREIGN KEY (id_empleado) REFERENCES Empleados(id_empleado),
    FOREIGN KEY (id_centro) REFERENCES CentrosTrabajo(id_centro)
);

-- Registro para las horas reales trabajadas que se confirman diaramente

CREATE TABLE Asistencias (
    id_asistencia INT AUTO_INCREMENT PRIMARY KEY,
    id_empleado INT NOT NULL,
    id_centro INT NOT NULL,
    fecha DATE NOT NULL,
    horas_laboradas DECIMAL(5,2) NOT NULL,
    FOREIGN KEY (id_empleado) REFERENCES Empleados(id_empleado),
    FOREIGN KEY (id_centro) REFERENCES CentrosTrabajo(id_centro)
);

-- ============================================================================
-- 1. El centro de trabajo con mayor cantidad de horas laboradas en el mes.
-- ============================================================================

SELECT 
    c.nombre_centro, 
    SUM(a.horas_laboradas) AS total_horas_mes
FROM Asistencias a
JOIN CentrosTrabajo c ON a.id_centro = c.id_centro
WHERE MONTH(a.fecha) = 6 AND YEAR(a.fecha) = 2024
GROUP BY c.id_centro, c.nombre_centro
ORDER BY total_horas_mes DESC
LIMIT 1;

-- ============================================================================
-- 2. El empleado con mayor cantidad de inasistencias por centro de trabajo.
-- Inasistencia = existe planificacion pero no hay registro de asistencia.
-- ============================================================================

WITH InasistenciasPorEmpleado AS (
    -- Se busca en las planifaciones que no tienen cruce en asistencias 
    SELECT 
        p.id_empleado,
        p.id_centro,
        COUNT(*) AS conteo_inasistencias
    FROM Planificaciones p
    LEFT JOIN Asistencias a
        ON p.id_empleado = a.id_empleado
        AND p.id_centro = a.id_centro
        AND p.fecha = a.fecha
    WHERE a.id_asistencia IS NULL
    GROUP BY p.id_empleado, p.id_centro
),
RankingPorCentro AS (
    -- Se asigna un ranking por centro de trabajo para identificar al empleado con mayor cantidad de inasistencias
    SELECT 
        i.id_centro,
        c.nombre_centro,
        i.id_empleado,
        e.nombre,
        i.conteo_inasistencias,
        RANK() OVER (PARTITION BY i.id_centro ORDER BY i.conteo_inasistencias DESC) as ranking
    FROM InasistenciasPorEmpleado i
    JOIN CentrosTrabajo c ON i.id_centro = c.id_centro
    JOIN Empleados e ON i.id_empleado = e.id_empleado
)
-- Se selecciona solo el primer lugar
SELECT
    nombre_centro,
    nombre AS empleado_mas_inasistencias,
    conteo_inasistencias
FROM RankingPorCentro
WHERE ranking = 1;

-- ============================================================================
-- 3. Cantidad de horas extras realizadas por un empleado en el mes
-- Horas extras = horas trabajadas - horas planificadas
-- ============================================================================

WITH HorasPlanificadasMes AS (
    SELECT id_empleado, SUM(horas_planificadas) as total_planificadas
    FROM Planificaciones
    WHERE MONTH(fecha) = 6 AND YEAR(fecha) = 2024
    GROUP BY id_empleado
),
HorasTrabajadasMes AS (
    SELECT id_empleado, SUM(horas_laboradas) as total_laboradas
    FROM Asistencias
    WHERE MONTH(fecha) = 6 AND YEAR(fecha) = 2024
    GROUP BY id_empleado
)
SELECT
    e.nombre,
    (IFNULL(hl.total_laboradas, 0) - IFNULL(hp.total_planificadas, 0)) AS horas_extras
FROM Empleados e
LEFT JOIN HorasPlanificadasMes hp ON e.id_empleado = hp.id_empleado
LEFT JOIN HorasTrabajadasMes hl ON e.id_empleado = hl.id_empleado
WHERE e.id_empleado = 1; -- Se coloca el id del empleado que se desea consultar, por ejemplo 1.

-- ============================================================================
-- DATOS DE PRUEBA
-- ============================================================================

INSERT INTO Empleados (nombre) VALUES 
('Luigi Suy'), ('Diego Suchite'), ('Ana Gomez');

INSERT INTO CentrosTrabajo (nombre_centro, encargado) VALUES 
('Sede Central - Zona 1', 'Don Mario'), 
('Sucursal Norte - Zona 18', 'Doña Julia');

INSERT INTO Planificaciones (id_empleado, id_centro, fecha, horas_planificadas) VALUES
(1, 1, '2024-06-01', 8.00),
(1, 1, '2024-06-02', 8.00),
(2, 2, '2024-06-01', 8.00),
(3, 1, '2024-06-01', 8.00);

INSERT INTO Asistencias (id_empleado, id_centro, fecha, horas_laboradas) VALUES
(1, 1, '2024-06-01', 10.00),
(2, 2, '2024-06-01', 8.00),
(3, 1, '2024-06-01', 8.00);

