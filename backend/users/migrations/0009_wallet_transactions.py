from decimal import Decimal

from django.db import migrations, models
import django.db.models.deletion
import uuid


def backfill_referral_wallets(apps, schema_editor):
    User = apps.get_model('users', 'User')
    WalletTransaction = apps.get_model('users', 'WalletTransaction')
    database = schema_editor.connection.alias
    for user in User.objects.using(database).exclude(referral_bonus_etb=0):
        amount = Decimal(str(user.referral_bonus_etb)).quantize(Decimal('0.01'))
        if amount <= 0:
            continue
        user.wallet_balance_etb = amount
        user.save(using=database, update_fields=['wallet_balance_etb'])
        WalletTransaction.objects.using(database).create(
            user_id=user.pk,
            transaction_type='referral_credit',
            amount_etb=amount,
            description='Previously tracked referral reward balance',
            idempotency_key=f'legacy-referral-balance:{user.pk}',
        )


class Migration(migrations.Migration):

    dependencies = [
        ('users', '0008_oil_change_reminder_tracking'),
    ]

    operations = [
        migrations.AddField(
            model_name='user',
            name='wallet_balance_etb',
            field=models.DecimalField(
                decimal_places=2,
                default=Decimal('0.00'),
                max_digits=10,
            ),
        ),
        migrations.CreateModel(
            name='WalletTransaction',
            fields=[
                (
                    'id',
                    models.UUIDField(
                        default=uuid.uuid4,
                        editable=False,
                        primary_key=True,
                        serialize=False,
                    ),
                ),
                (
                    'transaction_type',
                    models.CharField(
                        choices=[
                            ('referral_credit', 'Referral Credit'),
                            ('trip_discount', 'Trip Wallet Discount'),
                            ('trip_discount_refund', 'Trip Wallet Discount Refund'),
                        ],
                        max_length=32,
                    ),
                ),
                ('amount_etb', models.DecimalField(decimal_places=2, max_digits=10)),
                ('description', models.CharField(max_length=255)),
                ('idempotency_key', models.CharField(max_length=100, unique=True)),
                ('created_at', models.DateTimeField(auto_now_add=True)),
                (
                    'user',
                    models.ForeignKey(
                        on_delete=django.db.models.deletion.CASCADE,
                        related_name='wallet_transactions',
                        to='users.user',
                    ),
                ),
            ],
            options={
                'ordering': ['-created_at'],
            },
        ),
        migrations.RunPython(backfill_referral_wallets, migrations.RunPython.noop),
    ]
