import json
import os
from django.core.management.base import BaseCommand
from django.db import transaction
from gis_routing.models import Landmark, Junction, RoadSegment, RoadClass
from trips.models import Tariff
from users.models import User, DriverProfile

class Command(BaseCommand):
    help = 'Seeds 157 Debre Markos Landmarks, Road Graph Junctions, Segments with actual surface types & conditions, Tariffs, and Default Demo Accounts into PostgreSQL.'

    @transaction.atomic
    def handle(self, *args, **options):
        self.stdout.write(self.style.SUCCESS('Seeding complete Debre Markos Road Network & Surface Condition Dataset...'))

        # 0. Ensure Default Demo Accounts Exist (Admin, Passenger, Driver)
        admin_user, _ = User.objects.get_or_create(
            username='admin',
            defaults={
                'email': 'admin@debremarkos.edu.et',
                'role': 'admin',
                'full_name': 'System Administrator',
                'is_staff': True,
                'is_superuser': True,
            }
        )
        admin_user.set_password('adminpassword123')
        admin_user.save()

        pass_user, _ = User.objects.get_or_create(
            username='passenger',
            defaults={
                'phone_number': '+251911000000',
                'role': 'passenger',
                'full_name': 'Abebe Passenger',
            }
        )
        pass_user.set_password('password123')
        pass_user.save()

        drv_user, _ = User.objects.get_or_create(
            username='driver',
            defaults={
                'phone_number': '+251922000000',
                'role': 'driver',
                'full_name': 'Kebede Driver',
            }
        )
        drv_user.set_password('password123')
        drv_user.save()

        DriverProfile.objects.update_or_create(
            user=drv_user,
            defaults={
                'full_name': 'Kebede Driver',
                'phone_number': '+251922000000',
                'license_number': 'DL-DM-1234',
                'kebele_id_number': 'K-01-999',
                'vehicle_plate': '3-AM-12345',
                'bajaj_model': 'Bajaj RE 205',
                'status': 'approved',
                'is_online': True,
                'current_latitude': 10.3357,
                'current_longitude': 37.7285,
            }
        )
        self.stdout.write(self.style.SUCCESS('Seeded default demo accounts: admin, passenger, driver.'))

        # 1. Seed Active Tariff
        tariff, created = Tariff.objects.get_or_create(
            name='Standard Debre Markos Bajaj Tariff',
            defaults={
                'base_fare_etb': 20.0,
                'delivery_base_fare_etb': 25.0,
                'per_km_rate_etb': 10.0,
                'min_fare_etb': 30.0,
                'road_condition_surcharge_etb': 5.0,
                'is_active': True,
            }
        )
        if created:
            self.stdout.write(self.style.SUCCESS('Created default Tariff (Base: 20 ETB, Per-KM: 10 ETB)'))

        # 2. Seed Road Classes (Hierarchy)
        rc_primary, _ = RoadClass.objects.get_or_create(name='primary', defaults={'base_speed_kmh': 40.0, 'description': 'Main Arterial Road'})
        rc_secondary, _ = RoadClass.objects.get_or_create(name='secondary', defaults={'base_speed_kmh': 30.0, 'description': 'Connecting Connector Road'})
        rc_local, _ = RoadClass.objects.get_or_create(name='local', defaults={'base_speed_kmh': 20.0, 'description': 'Neighborhood Local Street'})
        self.stdout.write(self.style.SUCCESS('Seeded 3 Road Hierarchy Classes (Primary, Secondary, Local).'))

        # 3. Seed Landmarks from debre_markos_landmarks.json
        json_path = '/home/temesgen/Documents/Meter_taxi_debremarkos/debre_markos_landmarks.json'
        if os.path.exists(json_path):
            with open(json_path, 'r', encoding='utf-8') as f:
                landmarks_data = json.load(f)

            count = 0
            for item in landmarks_data:
                name_en = item.get('name', item.get('name_en', 'Unknown Landmark'))
                name_am = item.get('name_am', item.get('amharic_name', name_en))
                cat = item.get('category', item.get('category_code', 'DM-L'))
                kebele = item.get('kebele', 'Kebele 01')
                lat = float(item.get('latitude', item.get('lat', 10.3357)))
                lng = float(item.get('longitude', item.get('lng', 37.7285)))
                desc = item.get('description', '')

                Landmark.objects.update_or_create(
                    name_en=name_en,
                    defaults={
                        'name_am': name_am,
                        'category': cat,
                        'kebele': kebele,
                        'latitude': lat,
                        'longitude': lng,
                        'description': desc,
                    }
                )
                count += 1

            self.stdout.write(self.style.SUCCESS(f'Successfully seeded {count} Debre Markos landmarks into PostgreSQL!'))

        # 4. Seed Debre Markos Road Network Junction Nodes
        junctions_data = [
            ('J_PIASSA', 'አደባባይ (Adebabay Central Roundabout)', 10.3357, 37.7285),
            ('J_SHEWA_BER', 'Shewa Ber Hub Junction', 10.3420, 37.7310),
            ('J_MENAHARIYA', 'Autobus Menahariya Terminal Junction', 10.3280, 37.7240),
            ('J_DMU_MAIN', 'DMU Main Campus Entrance Junction', 10.3490, 37.7410),
            ('J_DIL_CHIBO', 'Dil Chibo Commercial Junction', 10.3380, 37.7290),
            ('J_CHEMOGA', 'Chemoga Bridge Junction', 10.3220, 37.7180),
            ('J_DMU_IOT', 'DMU IoT Campus Gate', 10.3550, 37.7480),
            ('J_GOZAMEN', 'Gozamen Hotel Roundabout', 10.3320, 37.7260),
            ('J_HOSPITAL', 'Debre Markos Referral Hospital Gate', 10.3400, 37.7350),
            ('J_AIRPORT', 'Debre Markos Airfield Road', 10.3150, 37.7100),
            ('J_TEKLEHAIMANOT', 'King Teklehaimanot Palace Gate', 10.3370, 37.7330),
            ('J_SEFI_SEFER', 'Sefi Sefer District Junction', 10.3450, 37.7380),
            ('J_ENDODAM', 'Endodam Kebele Junction', 10.3300, 37.7320),
            ('J_ABA_JIRU', 'Aba Jiru Sefer Junction', 10.3410, 37.7250),
        ]

        for j_id, name, lat, lng in junctions_data:
            Junction.objects.update_or_create(
                junction_id=j_id,
                defaults={'name': name, 'latitude': lat, 'longitude': lng}
            )
        self.stdout.write(self.style.SUCCESS(f'Seeded {len(junctions_data)} Debre Markos Junction nodes.'))

        # 5. Seed Debre Markos Road Segments with Surface Types & Agreed Condition Index (good, damaged, rough, poor)
        segments_data = [
            ('J_PIASSA', 'J_SHEWA_BER', 'Adebabay -> Shewa Ber Main Avenue (Bata Road)', 850.0, 'asphalt', 'good', 35.0, rc_primary),
            ('J_PIASSA', 'J_DIL_CHIBO', 'Adebabay -> Dil Chibo Commerce Street', 400.0, 'cobblestone', 'damaged', 25.0, rc_secondary),
            ('J_DIL_CHIBO', 'J_SHEWA_BER', 'Dil Chibo -> Shewa Ber Market Connector', 500.0, 'cobblestone', 'rough', 20.0, rc_local),
            ('J_SHEWA_BER', 'J_DMU_MAIN', 'Shewa Ber -> DMU Highway', 1400.0, 'asphalt', 'good', 40.0, rc_primary),
            ('J_DMU_MAIN', 'J_DMU_IOT', 'DMU Main Campus -> IoT Campus Road', 900.0, 'asphalt', 'good', 35.0, rc_secondary),
            ('J_PIASSA', 'J_GOZAMEN', 'Adebabay -> Gozamen Hotel Avenue', 550.0, 'asphalt', 'good', 30.0, rc_primary),
            ('J_GOZAMEN', 'J_MENAHARIYA', 'Gozamen -> Bus Terminal Road', 600.0, 'asphalt', 'damaged', 25.0, rc_secondary),
            ('J_MENAHARIYA', 'J_CHEMOGA', 'Bus Terminal -> Chemoga Bridge Road', 950.0, 'gravel', 'poor', 18.0, rc_local),
            ('J_CHEMOGA', 'J_AIRPORT', 'Chemoga Bridge -> Airfield Dirt Road', 1200.0, 'gravel', 'rough', 20.0, rc_local),
            ('J_SHEWA_BER', 'J_HOSPITAL', 'Shewa Ber -> Referral Hospital Avenue', 650.0, 'cobblestone', 'good', 25.0, rc_secondary),
            ('J_HOSPITAL', 'J_TEKLEHAIMANOT', 'Hospital -> Teklehaimanot Palace Street', 450.0, 'cobblestone', 'damaged', 20.0, rc_local),
            ('J_HOSPITAL', 'J_SEFI_SEFER', 'Hospital -> Sefi Sefer Road', 750.0, 'asphalt', 'good', 30.0, rc_secondary),
            ('J_SEFI_SEFER', 'J_DMU_MAIN', 'Sefi Sefer -> DMU Main Gate Connector', 600.0, 'asphalt', 'good', 30.0, rc_secondary),
            ('J_ENDODAM', 'J_PIASSA', 'Endodam -> Adebabay Access Street', 800.0, 'cobblestone', 'rough', 20.0, rc_local),
            ('J_ABA_JIRU', 'J_GOZAMEN', 'Aba Jiru -> Gozamen Hotel Connector', 650.0, 'gravel', 'poor', 15.0, rc_local),
        ]

        for u_id, v_id, name, dist, surface, cond, speed, r_class in segments_data:
            u_j = Junction.objects.get(junction_id=u_id)
            v_j = Junction.objects.get(junction_id=v_id)
            RoadSegment.objects.update_or_create(
                start_junction=u_j,
                end_junction=v_j,
                defaults={
                    'name': name,
                    'road_class': r_class,
                    'distance_meters': dist,
                    'surface_type': surface,
                    'condition_index': cond,
                    'speed_limit_kmh': speed,
                    'is_bidirectional': True,
                }
            )
        self.stdout.write(self.style.SUCCESS(f'Successfully seeded {len(segments_data)} Debre Markos Road Segments with surface types & agreed condition indices.'))

        self.stdout.write(self.style.SUCCESS('Debre Markos Road Surface Condition Dataset Seeding Completed!'))
