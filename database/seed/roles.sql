USE water_monitoring;

INSERT IGNORE INTO Role (role_name, role_description)
VALUES
    ('Administrator', 'Manages system users, settings, and employee access.'),
    ('Operator', 'Monitors water supply and sensor readings.'),
    ('Technician', 'Handles assigned maintenance work orders.'),
    ('Consumer', 'Views personal water meter and service information.');
