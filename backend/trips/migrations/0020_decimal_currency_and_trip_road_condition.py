from django.db import migrations, models
from decimal import Decimal


class Migration(migrations.Migration):

    dependencies = [
        ('trips', '0019_carpool_matching'),
    ]

    operations = [
        migrations.AlterField(
            model_name='tariff',
            name='base_fare_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('20.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='tariff',
            name='delivery_base_fare_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('25.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='tariff',
            name='per_km_rate_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('10.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='tariff',
            name='per_minute_rate_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('2.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='tariff',
            name='min_fare_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('30.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='tariff',
            name='good_road_adjustment_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('0.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='tariff',
            name='rough_road_adjustment_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('5.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='tariff',
            name='poor_road_adjustment_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('10.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='tariff',
            name='road_condition_surcharge_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('5.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='trip',
            name='fare_estimate_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('0.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='trip',
            name='fare_amount_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('0.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='trip',
            name='bid_amount_etb',
            field=models.DecimalField(blank=True, decimal_places=2, max_digits=12, null=True),
        ),
        migrations.AlterField(
            model_name='trip',
            name='fare_adjustment_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('0.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='trip',
            name='proposed_fare_amount_etb',
            field=models.DecimalField(blank=True, decimal_places=2, max_digits=12, null=True),
        ),
        migrations.AlterField(
            model_name='trip',
            name='wallet_credit_applied_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('0.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='trip',
            name='promo_discount_applied_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('0.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='trip',
            name='passenger_payable_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('0.00'), max_digits=12),
        ),
        migrations.AlterField(
            model_name='trip',
            name='insurance_fee_etb',
            field=models.DecimalField(decimal_places=2, default=Decimal('5.00'), max_digits=12),
        ),
        migrations.AddField(
            model_name='trip',
            name='road_condition',
            field=models.CharField(
                choices=[
                    ('good', 'Good'),
                    ('damaged', 'Damaged'),
                    ('rough', 'Rough'),
                    ('poor', 'Poor'),
                    ('unknown', 'Unknown'),
                ],
                default='unknown',
                max_length=20,
            ),
        ),
    ]
