import django.db.models.deletion
import uuid
from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('trips', '0018_lostandfoundreport'),
    ]

    operations = [
        migrations.AddField(
            model_name='trip',
            name='carpool_opt_in',
            field=models.BooleanField(default=False),
        ),
        migrations.CreateModel(
            name='CarpoolMatch',
            fields=[
                ('id', models.UUIDField(default=uuid.uuid4, editable=False, primary_key=True, serialize=False)),
                ('status', models.CharField(
                    choices=[
                        ('passenger_pending', 'Waiting for passenger consent'),
                        ('driver_pending', 'Waiting for driver acceptance'),
                        ('confirmed', 'Confirmed'),
                        ('declined', 'Declined'),
                        ('expired', 'Expired'),
                        ('cancelled', 'Cancelled'),
                        ('completed', 'Completed'),
                    ],
                    default='passenger_pending',
                    max_length=24,
                )),
                ('passenger_a_accepted_at', models.DateTimeField(blank=True, null=True)),
                ('passenger_b_accepted_at', models.DateTimeField(blank=True, null=True)),
                ('driver_accepted_at', models.DateTimeField(blank=True, null=True)),
                ('created_at', models.DateTimeField(auto_now_add=True)),
                ('updated_at', models.DateTimeField(auto_now=True)),
                ('trip_a', models.ForeignKey(
                    on_delete=django.db.models.deletion.CASCADE,
                    related_name='carpool_matches_a',
                    to='trips.trip',
                )),
                ('trip_b', models.ForeignKey(
                    on_delete=django.db.models.deletion.CASCADE,
                    related_name='carpool_matches_b',
                    to='trips.trip',
                )),
            ],
            options={
                'ordering': ['-created_at'],
                'indexes': [
                    models.Index(fields=['status', 'created_at'], name='carpool_status_created_idx'),
                ],
            },
        ),
        migrations.AddConstraint(
            model_name='carpoolmatch',
            constraint=models.CheckConstraint(
                condition=~models.Q(trip_a=models.F('trip_b')),
                name='carpool_distinct_trips',
            ),
        ),
    ]
