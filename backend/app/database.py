from collections.abc import Iterator
from contextlib import contextmanager
from threading import Lock

from mysql.connector.pooling import MySQLConnectionPool

from app.config import Settings
from app.errors import DomainError

PROCEDURES = frozenset(
    {
        "sp_add_distribution_zone",
        "sp_add_measurement_type",
        "sp_add_meter_reading",
        "sp_add_monitoring_station",
        "sp_add_pipe_segment",
        "sp_add_reservoir",
        "sp_add_sample_result",
        "sp_add_sensor",
        "sp_add_sensor_reading",
        "sp_add_treatment_plant",
        "sp_add_water_meter",
        "sp_add_water_source",
        "sp_add_zone_supply",
        "sp_assign_operator_to_zone",
        "sp_assign_technician_to_work_order",
        "sp_create_alert",
        "sp_create_employee",
        "sp_create_first_admin",
        "sp_create_water_sample",
        "sp_create_work_order",
        "sp_delete_distribution_zone",
        "sp_delete_reservoir",
        "sp_delete_treatment_plant",
        "sp_delete_water_source",
        "sp_generate_consumer_bill",
        "sp_link_reservoir_to_zone",
        "sp_link_source_to_plant",
        "sp_register_consumer",
        "sp_report_alerts",
        "sp_report_consumer_bills",
        "sp_report_consumer_usage",
        "sp_report_sample_results",
        "sp_report_sensor_readings",
        "sp_report_zone_supply",
        "sp_set_water_tariff",
        "sp_update_alert_status",
        "sp_update_work_order_status",
    }
)

SUCCESS_MESSAGES = frozenset(
    {
        "Administrator created",
        "Source linked to plant",
        "Reservoir linked to zone",
        "Operator assigned to zone",
        "Technician assigned",
        "Alert status updated",
        "Work order status updated",
        "Distribution zone deleted",
        "Reservoir deleted",
        "Treatment plant deleted",
        "Water source deleted",
    }
)


class Session:
    def __init__(self, connection):
        self.connection = connection

    def query(self, sql: str, params: tuple = ()) -> list[dict]:
        with self.connection.cursor(dictionary=True, buffered=True) as cursor:
            cursor.execute(sql, params)
            return cursor.fetchall()

    def one(self, sql: str, params: tuple = ()) -> dict | None:
        rows = self.query(sql, params)
        return rows[0] if rows else None

    def call(self, name: str, params: tuple = ()) -> list[dict]:
        if name not in PROCEDURES:
            raise ValueError("Unknown stored procedure")
        placeholders = ", ".join(["%s"] * len(params))
        rows = []
        with self.connection.cursor(dictionary=True, buffered=True) as cursor:
            cursor.execute(f"CALL {name}({placeholders})", params)
            while True:
                if cursor.with_rows:
                    rows.extend(cursor.fetchall())
                if not cursor.nextset():
                    break
        for row in rows:
            message = row.get("result")
            if message and message not in SUCCESS_MESSAGES:
                status = 422
                if message.endswith("not found"):
                    status = 404
                elif "already exists" in message or "overlaps" in message:
                    status = 409
                raise DomainError(message, status)
        return rows

    def lock(self, resource: str, identifier: int) -> dict:
        targets = {
            "meter": ("WaterMeter", "water_meter_id"),
            "work_order": ("MaintenanceWorkOrder", "work_order_id"),
            "zone": ("DistributionZone", "zone_id"),
        }
        table, key = targets[resource]
        row = self.one(f"SELECT * FROM {table} WHERE {key} = %s FOR UPDATE", (identifier,))
        if row is None:
            raise DomainError("Record not found", 404, "not_found")
        return row


class Database:
    def __init__(self, settings: Settings):
        self.settings = settings
        self._pool = None
        self._pool_lock = Lock()

    def connect(self):
        if self._pool is None:
            with self._pool_lock:
                if self._pool is None:
                    self._pool = MySQLConnectionPool(
                        pool_size=self.settings.db_pool_size,
                        pool_reset_session=True,
                        **self.settings.connection_options(),
                    )
        return self._pool.get_connection()

    @contextmanager
    def session(self) -> Iterator[Session]:
        connection = self.connect()
        try:
            connection.start_transaction(isolation_level="READ COMMITTED")
            yield Session(connection)
            connection.commit()
        except BaseException:
            connection.rollback()
            raise
        finally:
            connection.close()
