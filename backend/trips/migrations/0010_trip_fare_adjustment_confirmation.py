from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('trips', '0009_trip_payment_status'),
    ]

    operations = [
        migrations.AddField(
            model_name='trip',
            name='proposed_fare_amount_etb',
            field=models.FloatField(blank=True, null=True),
        ),
        migrations.AddField(
            model_name='trip',
            name='fare_adjustment_status',
            field=models.CharField(
                choices=[
                    ('none', 'No adjustment required'),
                    ('pending', 'Passenger confirmation pending'),
                    ('accepted', 'Accepted by passenger'),
                    ('rejected', 'Rejected by passenger'),
                ],
                default='none',
                max_length=10,
            ),
        ),
    ]
