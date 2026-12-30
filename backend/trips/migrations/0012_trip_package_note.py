from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('trips', '0011_trip_wallet_credit_and_schedule_notice'),
    ]

    operations = [
        migrations.AddField(
            model_name='trip',
            name='package_note',
            field=models.CharField(blank=True, default='', max_length=500),
        ),
    ]
