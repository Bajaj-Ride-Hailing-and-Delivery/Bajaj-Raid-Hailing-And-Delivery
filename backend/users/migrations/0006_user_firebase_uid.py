from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('users', '0005_driverprofile_insurance_renewal_date_and_more'),
    ]

    operations = [
        migrations.AddField(
            model_name='user',
            name='firebase_uid',
            field=models.CharField(blank=True, max_length=128, null=True, unique=True),
        ),
    ]
