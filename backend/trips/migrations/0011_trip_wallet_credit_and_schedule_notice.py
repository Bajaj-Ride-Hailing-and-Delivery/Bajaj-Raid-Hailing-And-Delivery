from django.db import migrations, models
from django.db.models import F


def initialize_passenger_payables(apps, schema_editor):
    Trip = apps.get_model('trips', 'Trip')
    database = schema_editor.connection.alias
    Trip.objects.using(database).update(passenger_payable_etb=F('fare_amount_etb'))


class Migration(migrations.Migration):

    dependencies = [
        ('trips', '0010_trip_fare_adjustment_confirmation'),
    ]

    operations = [
        migrations.AddField(
            model_name='trip',
            name='wallet_credit_applied_etb',
            field=models.FloatField(default=0.0),
        ),
        migrations.AddField(
            model_name='trip',
            name='passenger_payable_etb',
            field=models.FloatField(default=0.0),
        ),
        migrations.AddField(
            model_name='trip',
            name='scheduled_driver_notified_at',
            field=models.DateTimeField(blank=True, null=True),
        ),
        migrations.RunPython(initialize_passenger_payables, migrations.RunPython.noop),
    ]
