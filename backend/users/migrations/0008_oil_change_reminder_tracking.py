from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('users', '0007_cancellation_review'),
    ]

    operations = [
        migrations.AddField(
            model_name='driverprofile',
            name='last_oil_change_reminder_for',
            field=models.DateField(blank=True, null=True),
        ),
    ]
