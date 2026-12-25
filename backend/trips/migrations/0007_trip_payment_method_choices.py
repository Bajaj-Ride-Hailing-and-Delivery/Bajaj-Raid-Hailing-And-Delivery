# Generated manually for payment method choices
# STEP 4: Payment Method Selection (Cash/Telebirr/CBE Birr/Wallet)

from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('trips', '0006_tariff_per_minute_rate_etb'),
    ]

    operations = [
        migrations.AlterField(
            model_name='trip',
            name='payment_method',
            field=models.CharField(
                max_length=20,
                choices=[
                    ('cash', 'Cash (ETB)'),
                    ('telebirr', 'Telebirr'),
                    ('cbe_birr', 'CBE Birr'),
                    ('wallet', 'Driver Wallet'),
                ],
                default='cash',
                help_text='Payment method selected by passenger (SRS FR-PAYMENT-01)'
            ),
        ),
    ]
