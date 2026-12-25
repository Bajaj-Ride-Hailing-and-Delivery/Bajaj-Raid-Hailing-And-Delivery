# Generated manually for time-based fare component
# STEP 2: Time-Based Fare Component Implementation

from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('trips', '0005_tariff_good_road_adjustment_etb_and_more'),
    ]

    operations = [
        migrations.AddField(
            model_name='tariff',
            name='per_minute_rate_etb',
            field=models.FloatField(default=2.0, help_text='Fare per minute of trip duration (SRS FR-CORE-02)'),
        ),
    ]
