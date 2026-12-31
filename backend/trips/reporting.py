import csv
import re
from decimal import Decimal

from django.db.models import Count, Sum
from django.http import StreamingHttpResponse
from django.utils import timezone
from django.utils.dateparse import parse_date
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework import status

from users.permissions import CanViewReports

from .audit import record_activity
from .models import Trip


class _CsvBuffer:
    def write(self, value):
        return value


def _csv_cell(value):
    if isinstance(value, str) and re.match(r'^\s*[=+\-@]', value):
        return f"'{value}"
    return value if value is not None else ''


def _csv_response(filename, rows):
    writer = csv.writer(_CsvBuffer())

    def content():
        for row in rows:
            yield writer.writerow([_csv_cell(value) for value in row])

    response = StreamingHttpResponse(content(), content_type='text/csv; charset=utf-8')
    response['Content-Disposition'] = f'attachment; filename="{filename}"'
    response['X-Content-Type-Options'] = 'nosniff'
    return response


def _date_filter(queryset, request):
    start_text = request.query_params.get('start_date')
    end_text = request.query_params.get('end_date')
    start_date = parse_date(start_text) if start_text else None
    end_date = parse_date(end_text) if end_text else None
    if start_text and start_date is None:
        return None, Response(
            {'error': 'start_date must use YYYY-MM-DD format.'},
            status=status.HTTP_400_BAD_REQUEST,
        )
    if end_text and end_date is None:
        return None, Response(
            {'error': 'end_date must use YYYY-MM-DD format.'},
            status=status.HTTP_400_BAD_REQUEST,
        )
    if start_date and end_date and start_date > end_date:
        return None, Response(
            {'error': 'start_date must not be later than end_date.'},
            status=status.HTTP_400_BAD_REQUEST,
        )
    if start_date:
        queryset = queryset.filter(created_at__date__gte=start_date)
    if end_date:
        queryset = queryset.filter(created_at__date__lte=end_date)
    return queryset, None


def _trip_rows(trips):
    yield (
        'trip_id',
        'created_at',
        'status',
        'trip_type',
        'passenger',
        'driver',
        'pickup',
        'dropoff',
        'distance_km',
        'gross_fare_etb',
        'promo_discount_etb',
        'passenger_payable_etb',
        'payment_method',
        'payment_status',
        'municipal_commission_etb',
        'driver_net_earning_etb',
    )
    for trip in trips.iterator(chunk_size=1000):
        fare = Decimal(str(trip.fare_amount_etb or 0)).quantize(Decimal('0.01'))
        commission = (
            (fare * Decimal('0.10')).quantize(Decimal('0.01'))
            if trip.status == 'completed' and trip.driver_id
            else Decimal('0.00')
        )
        driver_net = fare - commission if trip.status == 'completed' and trip.driver_id else Decimal('0.00')
        yield (
            str(trip.id),
            timezone.localtime(trip.created_at).isoformat(),
            trip.status,
            trip.trip_type,
            trip.passenger.full_name or trip.passenger.username,
            trip.driver.full_name if trip.driver else '',
            trip.pickup_landmark_name,
            trip.dropoff_landmark_name,
            trip.distance_km,
            fare,
            trip.promo_discount_applied_etb,
            trip.passenger_payable_etb,
            trip.payment_method,
            trip.payment_status,
            commission,
            driver_net,
        )


def _earnings_rows(trips):
    yield (
        'driver_id',
        'driver_name',
        'vehicle_plate',
        'completed_trip_count',
        'gross_fare_etb',
        'municipal_commission_etb',
        'driver_net_earnings_etb',
    )
    summaries = (
        trips.filter(status='completed', driver__isnull=False)
        .values('driver_id', 'driver__full_name', 'driver__vehicle_plate')
        .annotate(
            completed_trip_count=Count('id'),
            gross_fare=Sum('fare_amount_etb'),
        )
        .order_by('driver__full_name', 'driver__vehicle_plate')
    )
    for row in summaries.iterator(chunk_size=1000):
        gross = Decimal(str(row['gross_fare'] or 0)).quantize(Decimal('0.01'))
        commission = (gross * Decimal('0.10')).quantize(Decimal('0.01'))
        yield (
            str(row['driver_id']),
            row['driver__full_name'],
            row['driver__vehicle_plate'],
            row['completed_trip_count'],
            gross,
            commission,
            gross - commission,
        )


@api_view(['GET'])
@permission_classes([IsAuthenticated, CanViewReports])
def export_admin_report(request):
    report_type = request.query_params.get('type', '').strip().lower()
    if report_type not in {'trips', 'earnings', 'revenue'}:
        return Response(
            {'error': "type must be one of: trips, earnings, revenue."},
            status=status.HTTP_400_BAD_REQUEST,
        )

    trips, error_response = _date_filter(
        Trip.objects.select_related('passenger', 'driver').order_by('created_at', 'id'),
        request,
    )
    if error_response:
        return error_response

    if report_type == 'earnings':
        rows = _earnings_rows(trips)
    elif report_type == 'revenue':
        rows = _trip_rows(
            trips.filter(status='completed', payment_status='paid', driver__isnull=False),
        )
    else:
        rows = _trip_rows(trips)

    record_activity(
        request,
        action='report.exported',
        object_type='report',
        object_id=report_type,
        metadata={
            'start_date': request.query_params.get('start_date', ''),
            'end_date': request.query_params.get('end_date', ''),
        },
    )
    today = timezone.localdate().isoformat()
    return _csv_response(
        f'{report_type}-report-{today}.csv',
        rows,
    )
