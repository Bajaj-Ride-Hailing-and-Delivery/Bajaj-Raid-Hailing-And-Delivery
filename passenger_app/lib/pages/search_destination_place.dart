import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:passenger_app/appInfo/app_info.dart';
import 'package:passenger_app/global/global_var.dart';
import 'package:passenger_app/l10n/app_localizations.dart';
import 'package:passenger_app/main.dart';
import 'package:passenger_app/methods/common_methods.dart';
import 'package:passenger_app/models/prediction_model.dart';
import 'package:passenger_app/services/landmark_service.dart';
import 'package:passenger_app/widgets/prediction_place_ui.dart';

class SearchDestinationPlace extends StatefulWidget {
  const SearchDestinationPlace({super.key});

  @override
  State<SearchDestinationPlace> createState() => _SearchDestinationPlaceState();
}

class _SearchDestinationPlaceState extends State<SearchDestinationPlace> {
  TextEditingController pickUpTextEditingController = TextEditingController();
  TextEditingController destinationTextEditingController =
      TextEditingController();

  List<PredictionModel> dropOffPredictionsPlacesList = [];
  String selectedCategory = "Nearest";

  Widget _buildCategoryChip(String label, String categoryKey, IconData icon) {
    final strings = AppLocalizations.of(context)!;
    final bool isSelected = selectedCategory == categoryKey;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedCategory = categoryKey;
          destinationTextEditingController.clear();
          final pickUpLoc = Provider.of<AppInfoClass>(context, listen: false).pickUpLocation;
          final userLat = pickUpLoc?.latitudePosition ?? 10.3357;
          final userLng = pickUpLoc?.longitudePosition ?? 37.7285;

          if (categoryKey == "Nearest") {
            final nearestMatches = LandmarkService().getNearestLandmarks(userLat, userLng, limit: 20);
            dropOffPredictionsPlacesList = nearestMatches.map((m) {
              final l = m.landmark;
              final distStr = m.distanceMeters < 1000
                  ? "${m.distanceMeters.round()}m"
                  : "${(m.distanceMeters / 1000).toStringAsFixed(1)}km";
              return PredictionModel(
                place_id: l.id,
                main_text: l.nameAm.isNotEmpty ? "${l.nameAm} (${l.name})" : l.name,
                secondary_text: "$distStr ${strings.away} • ${l.type} • ${l.kebele}",
              );
            }).toList();
          } else if (categoryKey == "All") {
            dropOffPredictionsPlacesList = LandmarkService().allLandmarks.map((l) => PredictionModel(
              place_id: l.id,
              main_text: l.nameAm.isNotEmpty ? "${l.nameAm} (${l.name})" : l.name,
              secondary_text: "${l.type} • ${l.kebele}",
            )).toList();
          } else {
            final filtered = LandmarkService().allLandmarks.where((l) {
              if (categoryKey == "Transport") return l.category == "Transport" || l.id.startsWith("DM-T");
              if (categoryKey == "Health") return l.category == "Health";
              if (categoryKey == "Residential") return l.category == "Residential" || l.id.startsWith("DM-N");
              if (categoryKey == "Market") return l.category == "Market";
              if (categoryKey == "Education") return l.category == "Education";
              if (categoryKey == "Religious") return l.category == "Religious";
              if (categoryKey == "Government") return l.category == "Government";
              if (categoryKey == "Landmark") return l.category == "Landmark";
              return true;
            }).toList();
            dropOffPredictionsPlacesList = filtered.map((l) => PredictionModel(
              place_id: l.id,
              main_text: l.nameAm.isNotEmpty ? "${l.nameAm} (${l.name})" : l.name,
              secondary_text: "${l.type} • ${l.kebele}",
            )).toList();
          }
        });
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.black : Colors.grey[200],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? Colors.black : Colors.grey[400]!),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? Colors.white : Colors.black87),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChipsBar(AppLocalizations strings) {
    return Container(
      height: 48,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _buildCategoryChip(strings.nearestToMe, "Nearest", Icons.near_me),
          _buildCategoryChip(strings.bajajStands, "Transport", Icons.local_taxi),
          _buildCategoryChip(strings.allPlaces, "All", Icons.place),
          _buildCategoryChip(strings.healthPlaces, "Health", Icons.local_hospital),
          _buildCategoryChip(strings.marketsHotels, "Market", Icons.storefront),
          _buildCategoryChip(strings.residentialAreas, "Residential", Icons.home),
          _buildCategoryChip(strings.schoolsUniversity, "Education", Icons.school),
          _buildCategoryChip(strings.religiousPlaces, "Religious", Icons.account_balance),
          _buildCategoryChip(strings.governmentOffices, "Government", Icons.business),
          _buildCategoryChip(strings.monuments, "Landmark", Icons.star),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    loadDebreMarkosLandmarks();
  }

  void loadDebreMarkosLandmarks() async {
    await LandmarkService().loadLandmarks();
    if (mounted) {
      final strings = AppLocalizations.of(context)!;
      final pickUpLoc = Provider.of<AppInfoClass>(context, listen: false).pickUpLocation;
      final userLat = pickUpLoc?.latitudePosition ?? 10.3357;
      final userLng = pickUpLoc?.longitudePosition ?? 37.7285;
      final nearestMatches = LandmarkService().getNearestLandmarks(userLat, userLng, limit: 15);
      setState(() {
        dropOffPredictionsPlacesList = nearestMatches.map((m) {
          final l = m.landmark;
          final distStr = m.distanceMeters < 1000
              ? "${m.distanceMeters.round()}m ${strings.away}"
              : "${(m.distanceMeters / 1000).toStringAsFixed(1)}km ${strings.away}";
          return PredictionModel(
            place_id: l.id,
            main_text: l.nameAm.isNotEmpty ? "${l.nameAm} (${l.name})" : l.name,
            secondary_text: "$distStr • ${l.type} • ${l.kebele}",
          );
        }).toList();
      });
    }
  }

  searchLocation(String locationName) async {
    final strings = AppLocalizations.of(context)!;
    final query = locationName.trim();
    final pickUpLoc = Provider.of<AppInfoClass>(context, listen: false).pickUpLocation;
    final userLat = pickUpLoc?.latitudePosition ?? 10.3357;
    final userLng = pickUpLoc?.longitudePosition ?? 37.7285;

    if (query.isEmpty) {
      loadDebreMarkosLandmarks();
      return;
    }

    // 1. Search Debre Markos local landmarks (English & Amharic, Nearest First)
    final localMatches = LandmarkService().search(query, userLat: userLat, userLng: userLng);
    List<PredictionModel> predictionsList = localMatches
        .map(
          (l) => PredictionModel(
            place_id: l.id,
            main_text: l.nameAm.isNotEmpty ? "${l.nameAm} (${l.name})" : l.name,
            secondary_text: "${l.type} • ${l.kebele}",
          ),
        )
        .toList();

    // 2. Fall back / append Google Places API if configured
    if (googleMapKey.isNotEmpty && query.length > 2) {
      try {
        String apiPlacesUrl =
            "https://maps.googleapis.com/maps/api/place/autocomplete/json?input=$query&key=$googleMapKey&components=country:et";
        var responseFromPlacesAPI =
            await CommonMethods.sendRequestToAPI(apiPlacesUrl);

        if (responseFromPlacesAPI != "error" &&
            responseFromPlacesAPI["status"] == "OK") {
          var predictionsResultsInJson = responseFromPlacesAPI["predictions"];
          var googleList = (predictionsResultsInJson as List)
              .map((e) => PredictionModel.fromJson(e))
              .toList();
          predictionsList.addAll(googleList);
        }
      } catch (e) {
        // Fallback gracefully to local landmarks
      }
    }

    if (mounted) {
      setState(() {
        dropOffPredictionsPlacesList = predictionsList;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    String userAddress = Provider.of<AppInfoClass>(context)
            .pickUpLocation
            ?.humanReadableAddress ??
        strings.defaultLocationName;

    if (pickUpTextEditingController.text.isEmpty ||
        pickUpTextEditingController.text == strings.defaultLocationName ||
        pickUpTextEditingController.text == 'Debre Markos, Ethiopia') {
      pickUpTextEditingController.text = userAddress;
    }
    mq = MediaQuery.sizeOf(context);
    return SafeArea(
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              Card(
                elevation: 5,
                
                child: Container(
                  //height: mq.height * 0.25,
                  decoration: const BoxDecoration(
                    //color: Colors.black12,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 5.0,
                        spreadRadius: 0.5,
                        offset: Offset(0.7, 0.7),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(
                        left: 24, top: 20, right: 24, bottom: 30),
                    child: Column(
                      children: [
                        const SizedBox(
                          height: 6,
                        ),
                        Stack(
                          children: [
                            GestureDetector(
                              onTap: () {
                                Navigator.pop(context);
                              },
                              child: const Icon(
                                Icons.arrow_back,
                                color: Colors.black,
                              ),
                            ),
                            Center(
                              child: Text(
                                strings.setDropoffLocation,
                                style: TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            )
                          ],
                        ),
                        const SizedBox(
                          height: 18,
                        ),
                        Row(
                          children: [
                            Image.asset(
                              "assets/images/initial.png",
                              height: 16,
                              width: 16,
                            ),
                            const SizedBox(
                              width: 18,
                            ),
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white60,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(3),
                                  child: TextField(
                                    controller: pickUpTextEditingController,
                                    decoration: InputDecoration(
                                      hintText: strings.pickupAddress,
                                      fillColor: Colors.white60,
                                      filled: true,
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.only(
                                          left: 11, top: 9, bottom: 9),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(
                          height: 11,
                        ),
                        Row(
                          children: [
                            Image.asset(
                              "assets/images/final.png",
                              height: 16,
                              width: 16,
                            ),
                            const SizedBox(
                              width: 18,
                            ),
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white60,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(3),
                                  child: TextField(
                                    controller: destinationTextEditingController,
                                    onChanged: (value) {
                                      searchLocation(value);
                                    },
                                    decoration: InputDecoration(
                                      hintText: strings.destinationAddress,
                                      fillColor: Colors.white60,
                                      filled: true,
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.only(
                                          left: 11, top: 9, bottom: 9),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _buildCategoryChipsBar(strings),
              //diplay the prediction results
              (dropOffPredictionsPlacesList.isNotEmpty)
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 5,
                        horizontal: 5,
                      ),
                      child: ListView.separated(
                        padding: EdgeInsets.zero,
                        
                        
                        itemBuilder: (context, index) {
                          return Card(
                            //color: Colors.white10,
                            elevation: 5,
                            
                            
                            child: PredictionPlaceUI(
                              predictedPlaceData:
                                  dropOffPredictionsPlacesList[index],
                            ),
                          );
                        },
                        separatorBuilder: (BuildContext context, int index) =>
                            const SizedBox(
                          height: 10,
                        ),
                        itemCount: dropOffPredictionsPlacesList.length,
                        shrinkWrap: true,
                        physics: const ClampingScrollPhysics(),
                      ),
                    )
                  : Container(),
            ],
          ),
        ),
      ),
    );
  }
}
