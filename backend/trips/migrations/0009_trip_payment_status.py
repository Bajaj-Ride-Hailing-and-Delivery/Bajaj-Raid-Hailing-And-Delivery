from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('trips', '0008_trip_actual_distance_km_trip_actual_duration_minutes_and_more'),
    ]

    operations = [
        migrations.AddField(
            model_name='trip',
            name='bid_amount_etb',
            field=models.FloatField(blank=True, null=True),
        ),
        migrations.AddField(
            model_name='trip',
            name='payment_status',
            field=models.CharField(
                choices=[('pending', 'Pending'), ('paid', 'Paid')],
                default='pending',
                max_length=10,
            ),
        ),
    ]
