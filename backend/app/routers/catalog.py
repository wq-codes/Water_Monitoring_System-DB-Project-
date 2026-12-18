from dataclasses import dataclass
from typing import Annotated

from fastapi import APIRouter, HTTPException, Path, Query

from app import schemas
from app.dependencies import AdminDep, SessionDep, UserDep, call_one, consumer_scope, page
from app.errors import DomainError

router = APIRouter(tags=["Records"])


@dataclass(frozen=True)
class Resource:
    path: str
    table: str
    key: str | None
    columns: str
    create_model: type[schemas.Input] | None = None
    procedure: str | None = None
    access: str = "staff"
    filters: tuple[str, ...] = ()
    delete_procedure: str | None = None


RESOURCES = (
    Resource("roles", "Role", "role_id", "role_id, role_name, role_description", access="admin"),
    Resource(
        "users",
        "SystemUser",
        "user_id",
        "user_id, role_id, username, email, account_status, created_at",
        access="admin",
        filters=("role_id",),
    ),
    Resource(
        "water-sources",
        "WaterSource",
        "water_source_id",
        "water_source_id, source_name, source_type, location_description",
        schemas.WaterSourceCreate,
        "sp_add_water_source",
        delete_procedure="sp_delete_water_source",
    ),
    Resource(
        "treatment-plants",
        "TreatmentPlant",
        "treatment_plant_id",
        "treatment_plant_id, plant_name, location_description",
        schemas.TreatmentPlantCreate,
        "sp_add_treatment_plant",
        delete_procedure="sp_delete_treatment_plant",
    ),
    Resource(
        "source-plant-links",
        "PlantSource",
        None,
        "water_source_id, treatment_plant_id, connected_on",
        schemas.SourcePlantLink,
        "sp_link_source_to_plant",
        filters=("water_source_id", "treatment_plant_id"),
    ),
    Resource(
        "reservoirs",
        "Reservoir",
        "reservoir_id",
        "reservoir_id, treatment_plant_id, reservoir_name, capacity_volume",
        schemas.ReservoirCreate,
        "sp_add_reservoir",
        filters=("treatment_plant_id",),
        delete_procedure="sp_delete_reservoir",
    ),
    Resource(
        "zones",
        "DistributionZone",
        "zone_id",
        "zone_id, operator_user_id, zone_name, zone_type, location_description",
        schemas.ZoneCreate,
        "sp_add_distribution_zone",
        filters=("operator_user_id",),
        delete_procedure="sp_delete_distribution_zone",
    ),
    Resource(
        "reservoir-zone-links",
        "ReservoirZone",
        None,
        "reservoir_id, zone_id",
        schemas.ReservoirZoneLink,
        "sp_link_reservoir_to_zone",
        filters=("reservoir_id", "zone_id"),
    ),
    Resource(
        "pipes",
        "PipeSegment",
        "pipe_segment_id",
        "pipe_segment_id, zone_id, pipe_code, material, length_m, installed_on",
        schemas.PipeCreate,
        "sp_add_pipe_segment",
        filters=("zone_id",),
    ),
    Resource(
        "stations",
        "MonitoringStation",
        "station_id",
        "station_id, zone_id, station_name, location_description",
        schemas.StationCreate,
        "sp_add_monitoring_station",
        filters=("zone_id",),
    ),
    Resource(
        "measurement-types",
        "MeasurementType",
        "measurement_type_id",
        "measurement_type_id, measurement_name, unit_name",
        schemas.MeasurementTypeCreate,
        "sp_add_measurement_type",
    ),
    Resource(
        "sensors",
        "Sensor",
        "sensor_id",
        "sensor_id, station_id, measurement_type_id, serial_number, installed_on, sensor_status",
        schemas.SensorCreate,
        "sp_add_sensor",
        filters=("station_id", "measurement_type_id"),
    ),
    Resource(
        "sensor-readings",
        "SensorReading",
        "sensor_reading_id",
        "sensor_reading_id, sensor_id, reading_value, recorded_at",
        filters=("sensor_id",),
    ),
    Resource(
        "water-samples",
        "WaterSample",
        "water_sample_id",
        "water_sample_id, station_id, collected_by_user_id, sample_code, collected_at",
        filters=("station_id",),
    ),
    Resource(
        "sample-results",
        "SampleResult",
        "sample_result_id",
        "sample_result_id, water_sample_id, measurement_type_id, result_value, tested_at",
        filters=("water_sample_id", "measurement_type_id"),
    ),
    Resource(
        "alerts",
        "Alert",
        "alert_id",
        "alert_id, station_id, sensor_reading_id, sample_result_id, severity, alert_message, alert_status, created_at, resolved_at",
        filters=("station_id",),
    ),
    Resource(
        "work-orders",
        "MaintenanceWorkOrder",
        "work_order_id",
        "work_order_id, alert_id, assigned_user_id, work_order_title, work_order_details, work_order_status, opened_at, closed_at",
        access="work_order",
        filters=("assigned_user_id", "alert_id"),
    ),
    Resource(
        "zone-supplies",
        "ZoneSupply",
        "zone_supply_id",
        "zone_supply_id, reservoir_id, zone_id, recorded_by_user_id, period_start, period_end, volume_supplied",
        filters=("zone_id", "reservoir_id"),
    ),
    Resource(
        "consumers",
        "Consumer",
        "consumer_id",
        "consumer_id, user_id, consumer_name, email, phone, service_address",
        access="consumer",
    ),
    Resource(
        "water-meters",
        "WaterMeter",
        "water_meter_id",
        "water_meter_id, consumer_id, meter_number, installed_on, meter_status",
        access="consumer",
        filters=("consumer_id",),
    ),
    Resource(
        "meter-readings",
        "MeterReading",
        "meter_reading_id",
        "meter_reading_id, water_meter_id, reading_value, recorded_at",
        access="consumer_meter",
        filters=("water_meter_id",),
    ),
    Resource(
        "bills",
        "WaterBill",
        "bill_id",
        "bill_id, consumer_id, water_meter_id, period_start, period_end, opening_reading, closing_reading, usage_units, rate_per_unit, currency_code, amount_due, generated_at",
        access="consumer",
        filters=("consumer_id", "water_meter_id"),
    ),
)


def access_conditions(resource: Resource, user: schemas.User) -> tuple[list[str], list]:
    if resource.access == "admin" and user.role_name != "Administrator":
        raise HTTPException(403, "Administrator access is required")
    if user.role_name == "Consumer":
        if resource.access not in {"consumer", "consumer_meter"}:
            raise HTTPException(403, "Your role cannot access these records")
        consumer_id = consumer_scope(user, None)
        if resource.access == "consumer_meter":
            return [
                "water_meter_id IN (SELECT water_meter_id FROM WaterMeter WHERE consumer_id = %s)"
            ], [consumer_id]
        return ["consumer_id = %s"], [consumer_id]
    if resource.access in {"consumer", "consumer_meter"} and user.role_name != "Administrator":
        raise HTTPException(403, "Administrator or account owner access is required")
    if resource.access == "work_order" and user.role_name == "Technician":
        return ["assigned_user_id = %s"], [user.user_id]
    return [], []


def make_list(resource: Resource):
    def endpoint(
        session: SessionDep,
        user: UserDep,
        limit: Annotated[int, Query(ge=1, le=500)] = 100,
        offset: Annotated[int, Query(ge=0, le=1000000)] = 0,
        filter_by: Annotated[
            str | None, Query(description="Allowed fields: " + ", ".join(resource.filters))
        ] = None,
        filter_value: Annotated[int | None, Query(gt=0, le=18446744073709551615)] = None,
    ):
        conditions, params = access_conditions(resource, user)
        if (filter_by is None) != (filter_value is None):
            raise DomainError("Provide filter_by and filter_value together")
        if filter_by is not None:
            if filter_by not in resource.filters:
                raise DomainError("Unsupported filter field")
            conditions.append(f"{filter_by} = %s")
            params.append(filter_value)
        where = " WHERE " + " AND ".join(conditions) if conditions else ""
        order = resource.key or resource.columns
        rows = session.query(
            f"SELECT {resource.columns} FROM {resource.table}{where} ORDER BY {order} LIMIT %s OFFSET %s",
            (*params, limit + 1, offset),
        )
        return page(rows, limit, offset, already_sliced=True)

    return endpoint


def make_detail(resource: Resource):
    def endpoint(
        record_id: Annotated[int, Path(gt=0, le=18446744073709551615)],
        session: SessionDep,
        user: UserDep,
    ):
        conditions, params = access_conditions(resource, user)
        conditions.append(f"{resource.key} = %s")
        row = session.one(
            f"SELECT {resource.columns} FROM {resource.table} WHERE " + " AND ".join(conditions),
            (*params, record_id),
        )
        if not row:
            raise DomainError("Record not found", 404, "not_found")
        return {"data": row}

    return endpoint


def make_create(resource: Resource):
    def endpoint(payload, session: SessionDep, user: AdminDep):
        return call_one(session, resource.procedure, *payload.model_dump().values())

    endpoint.__annotations__["payload"] = resource.create_model
    return endpoint


def make_delete(resource: Resource):
    procedure = resource.delete_procedure
    if procedure is None:
        raise ValueError("A delete procedure is required")

    def endpoint(
        record_id: Annotated[int, Path(gt=0, le=4294967295)],
        session: SessionDep,
        user: AdminDep,
    ):
        return call_one(session, procedure, record_id)

    return endpoint


for resource in RESOURCES:
    router.add_api_route(
        f"/{resource.path}",
        make_list(resource),
        methods=["GET"],
        response_model=schemas.PageResponse,
        name=f"list_{resource.path.replace('-', '_')}",
        summary=f"List {resource.path.replace('-', ' ')}",
    )
    if resource.key:
        router.add_api_route(
            f"/{resource.path}/{{record_id}}",
            make_detail(resource),
            methods=["GET"],
            response_model=schemas.DataResponse,
            name=f"get_{resource.path.replace('-', '_')}",
            summary=f"Get {resource.path.replace('-', ' ')} record",
        )
    if resource.delete_procedure:
        router.add_api_route(
            f"/{resource.path}/{{record_id}}",
            make_delete(resource),
            methods=["DELETE"],
            response_model=schemas.DataResponse,
            name=f"delete_{resource.path.replace('-', '_')}",
            summary=f"Delete {resource.path.replace('-', ' ')} record",
            description=f"Administrator access. Calls `{resource.delete_procedure}` and refuses deletion when dependent records exist.",
        )
    if resource.create_model:
        router.add_api_route(
            f"/{resource.path}",
            make_create(resource),
            methods=["POST"],
            status_code=201,
            response_model=schemas.DataResponse,
            name=f"create_{resource.path.replace('-', '_')}",
            summary=f"Create {resource.path.replace('-', ' ')}",
            description=f"Administrator access. Calls `{resource.procedure}`.",
        )
