from datetime import UTC, date, datetime
from decimal import Decimal
from typing import Annotated, Any, Literal, Self

from pydantic import (
    AfterValidator,
    BaseModel,
    ConfigDict,
    EmailStr,
    Field,
    SecretStr,
    field_validator,
    model_validator,
)

RoleName = Literal["Administrator", "Operator", "Technician", "Consumer"]
EmployeeRole = Literal["Operator", "Technician"]
AlertStatus = Literal["Open", "In Progress", "Resolved"]
Severity = Literal["Low", "Medium", "High", "Critical"]
WorkOrderStatus = Literal["Open", "In Progress", "Completed", "Cancelled"]
ID = Annotated[int, Field(gt=0, le=4294967295)]
BigID = Annotated[int, Field(gt=0, le=18446744073709551615)]
Value14_4 = Annotated[Decimal, Field(max_digits=14, decimal_places=4, allow_inf_nan=False)]
Volume = Annotated[Decimal, Field(ge=0, max_digits=14, decimal_places=2, allow_inf_nan=False)]
MeterValue = Annotated[Decimal, Field(ge=0, max_digits=14, decimal_places=3, allow_inf_nan=False)]
Password = Annotated[SecretStr, Field(min_length=10, max_length=128)]
Text40 = Annotated[str, Field(min_length=1, max_length=40)]
Text50 = Annotated[str, Field(min_length=1, max_length=50)]
Text60 = Annotated[str, Field(min_length=1, max_length=60)]
Text80 = Annotated[str, Field(min_length=1, max_length=80)]
Text100 = Annotated[str, Field(min_length=1, max_length=100)]
Text120 = Annotated[str, Field(min_length=1, max_length=120)]
Text150 = Annotated[str, Field(min_length=1, max_length=150)]
Text255 = Annotated[str, Field(min_length=1, max_length=255)]


def utc_datetime(value: datetime) -> datetime:
    if value.tzinfo:
        value = value.astimezone(UTC).replace(tzinfo=None)
    if not 1000 <= value.year <= 9999:
        raise ValueError("Datetime is outside the MySQL DATETIME range")
    if value.microsecond:
        raise ValueError(
            "Use whole-second timestamps; this database stores DATETIME without fractions"
        )
    return value


DatabaseTime = Annotated[datetime, AfterValidator(utc_datetime)]


class Input(BaseModel):
    model_config = ConfigDict(extra="forbid")

    @field_validator("*", mode="before")
    @classmethod
    def trim_strings(cls, value: Any, info):
        if isinstance(value, str) and info.field_name != "password":
            return value.strip()
        return value


class AccountCreate(Input):
    username: Annotated[str, Field(min_length=3, max_length=80, pattern=r"^[a-zA-Z0-9_.-]+$")]
    email: EmailStr
    password: Password

    @field_validator("username", "email")
    @classmethod
    def normalize_login(cls, value: str) -> str:
        if len(value) > 254:
            raise ValueError("Email is too long")
        return value.lower()


class ConsumerCreate(AccountCreate):
    consumer_name: Text150
    phone: Text40 | None = None
    service_address: Text255


class EmployeeCreate(AccountCreate):
    role_name: EmployeeRole


class Login(Input):
    username: Annotated[str, Field(min_length=1, max_length=254)]
    password: Annotated[SecretStr, Field(min_length=1, max_length=128)]


class User(BaseModel):
    user_id: ID
    username: str
    email: str
    role_name: RoleName
    account_status: Literal["Active", "Disabled"]
    created_at: datetime
    consumer_id: ID | None = None


class Token(BaseModel):
    access_token: str
    token_type: Literal["bearer"] = "bearer"
    expires_in: int
    user: User


class DataResponse(BaseModel):
    data: dict[str, Any]


class PageResponse(BaseModel):
    data: list[dict[str, Any]]
    limit: int
    offset: int
    has_more: bool


class WaterSourceCreate(Input):
    source_name: Text120
    source_type: Text50
    location_description: Text255 | None = None


class TreatmentPlantCreate(Input):
    plant_name: Text120
    location_description: Text255 | None = None


class SourcePlantLink(Input):
    water_source_id: ID
    treatment_plant_id: ID
    connected_on: date | None = None


class ReservoirCreate(Input):
    treatment_plant_id: ID
    reservoir_name: Text120
    capacity_volume: Volume


class ZoneCreate(Input):
    zone_name: Text100
    zone_type: Text50
    location_description: Text255 | None = None


class ReservoirZoneLink(Input):
    reservoir_id: ID
    zone_id: ID


class PipeCreate(Input):
    zone_id: ID
    pipe_code: Text60
    material: Text60
    length_m: Annotated[Decimal, Field(gt=0, max_digits=10, decimal_places=2)] | None = None
    installed_on: date | None = None


class StationCreate(Input):
    zone_id: ID | None = None
    station_name: Text120
    location_description: Text255 | None = None


class MeasurementTypeCreate(Input):
    measurement_name: Text100
    unit_name: Text40


class SensorCreate(Input):
    station_id: ID
    measurement_type_id: ID
    serial_number: Text100
    installed_on: date | None = None


class UserAssignment(Input):
    user_id: ID


class SensorReadingCreate(Input):
    sensor_id: ID
    reading_value: Value14_4
    recorded_at: DatabaseTime | None = None


class SampleCreate(Input):
    station_id: ID
    sample_code: Text80
    collected_at: DatabaseTime | None = None


class SampleResultCreate(Input):
    water_sample_id: BigID
    measurement_type_id: ID
    result_value: Value14_4
    tested_at: DatabaseTime | None = None


class AlertCreate(Input):
    station_id: ID
    sensor_reading_id: BigID | None = None
    sample_result_id: BigID | None = None
    severity: Severity
    alert_message: Annotated[str, Field(min_length=1, max_length=500)]

    @model_validator(mode="after")
    def one_source(self) -> Self:
        if (self.sensor_reading_id is None) == (self.sample_result_id is None):
            raise ValueError("Provide exactly one sensor_reading_id or sample_result_id")
        return self


class AlertStatusUpdate(Input):
    alert_status: AlertStatus


class WorkOrderCreate(Input):
    alert_id: BigID
    work_order_title: Text150
    work_order_details: Annotated[str, Field(min_length=1, max_length=1000)] | None = None


class WorkOrderStatusUpdate(Input):
    work_order_status: WorkOrderStatus


class SupplyCreate(Input):
    zone_id: ID
    reservoir_id: ID
    period_start: DatabaseTime
    period_end: DatabaseTime
    volume_supplied: Volume

    @model_validator(mode="after")
    def valid_period(self) -> Self:
        if self.period_end < self.period_start:
            raise ValueError("period_end must be at or after period_start")
        return self


class MeterCreate(Input):
    consumer_id: ID
    meter_number: Text100
    installed_on: date | None = None


class MeterReadingCreate(Input):
    water_meter_id: ID
    reading_value: MeterValue
    recorded_at: DatabaseTime | None = None


class TariffUpdate(Input):
    rate_per_unit: Annotated[Decimal, Field(ge=0, max_digits=12, decimal_places=4)]
    currency_code: Annotated[str, Field(pattern=r"^[A-Za-z]{3}$")]

    @field_validator("currency_code")
    @classmethod
    def uppercase_currency(cls, value: str) -> str:
        return value.upper()


class BillCreate(Input):
    water_meter_id: ID
    period_start: DatabaseTime
    period_end: DatabaseTime

    @model_validator(mode="after")
    def valid_period(self) -> Self:
        if self.period_end <= self.period_start:
            raise ValueError("period_end must be after period_start")
        return self


class TimeFilters(Input):
    from_time: DatabaseTime | None = None
    to_time: DatabaseTime | None = None
    limit: Annotated[int, Field(ge=1, le=500)] = 100
    offset: Annotated[int, Field(ge=0, le=1000000)] = 0

    @model_validator(mode="after")
    def valid_range(self) -> Self:
        if self.from_time and self.to_time and self.to_time < self.from_time:
            raise ValueError("to_time must be at or after from_time")
        return self


class SensorReportFilters(TimeFilters):
    station_id: ID | None = None


class SampleReportFilters(SensorReportFilters):
    measurement_type_id: ID | None = None


class AlertReportFilters(SensorReportFilters):
    alert_status: AlertStatus | None = None
    severity: Severity | None = None


class ZoneReportFilters(TimeFilters):
    zone_id: ID | None = None


class ConsumerReportFilters(TimeFilters):
    consumer_id: ID | None = None
