import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:passenger_app/appInfo/app_info.dart';
import 'package:passenger_app/global/global_var.dart';
import 'package:passenger_app/l10n/app_localizations.dart';
import 'package:passenger_app/methods/common_methods.dart';
import 'package:passenger_app/models/address_models.dart';
import 'package:passenger_app/models/landmark_model.dart';
import 'package:passenger_app/models/prediction_model.dart';
import 'package:passenger_app/services/landmark_service.dart';
import 'package:passenger_app/widgets/loading_dialog.dart';

class PredictionPlaceUI extends StatefulWidget {
  final PredictionModel? predictedPlaceData;

  const PredictionPlaceUI({super.key, this.predictedPlaceData});

  @override
  State<PredictionPlaceUI> createState() => _PredictionPlaceUIState();
}

class _PredictionPlaceUIState extends State<PredictionPlaceUI> {
  fetchClickedPlaceDetails(String placeId) async {
    final strings = AppLocalizations.of(context)!;
    // Ensure landmarks are loaded
    if (!LandmarkService().isLoaded || LandmarkService().allLandmarks.isEmpty) {
      await LandmarkService().loadLandmarks();
    }

    // Try finding by landmark ID or matching by name
    Landmark? landmark;
    try {
      landmark = LandmarkService().allLandmarks.firstWhere(
        (l) => l.id == placeId,
      );
    } catch (_) {
      if (widget.predictedPlaceData != null &&
          widget.predictedPlaceData!.main_text != null) {
        final matches =
            LandmarkService().search(widget.predictedPlaceData!.main_text!);
        if (matches.isNotEmpty) {
          landmark = matches.first;
        }
      }
    }

    if (landmark != null) {
      AddressModel dropOffLocation = AddressModel();
      dropOffLocation.placeName = landmark.nameAm.isNotEmpty
          ? "${landmark.nameAm} (${landmark.name})"
          : landmark.name;
      dropOffLocation.latitudePosition = landmark.latitude;
      dropOffLocation.longitudePosition = landmark.longitude;
      dropOffLocation.placeID = landmark.id;
      dropOffLocation.humanReadableAddress =
          "${landmark.nameAm.isNotEmpty ? landmark.nameAm : landmark.name}, ${landmark.kebele}";

      Provider.of<AppInfoClass>(context, listen: false)
          .updateDropOffLocation(dropOffLocation);

      Navigator.pop(context, "placeSelected");
      return;
    }

    // Fallback if Google Map API key is available
    if (googleMapKey.isNotEmpty) {
      showDialog(
        barrierDismissible: false,
        context: context,
        builder: (BuildContext context) =>
            LoadingDialog(messageText: strings.gettingPlaceDetails),
      );

      String urlPlaceDetailAPI =
          "https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&key=$googleMapKey";
      var responseFromPlaceDetailsAPI =
          await CommonMethods.sendRequestToAPI(urlPlaceDetailAPI);

      Navigator.pop(context);

      if (responseFromPlaceDetailsAPI != "error" &&
          responseFromPlaceDetailsAPI["status"] == "OK") {
        AddressModel dropOffLocation = AddressModel();
        dropOffLocation.placeName =
            responseFromPlaceDetailsAPI["result"]["name"];
        dropOffLocation.latitudePosition =
            responseFromPlaceDetailsAPI["result"]["geometry"]["location"]["lat"];
        dropOffLocation.longitudePosition =
            responseFromPlaceDetailsAPI["result"]["geometry"]["location"]["lng"];
        dropOffLocation.placeID = placeId;

        Provider.of<AppInfoClass>(context, listen: false)
            .updateDropOffLocation(dropOffLocation);

        Navigator.pop(context, "placeSelected");
        return;
      }
    }

    // Default safe fallback for Debre Markos
    AddressModel dropOffLocation = AddressModel();
    dropOffLocation.placeName =
        widget.predictedPlaceData?.main_text ?? strings.defaultDestinationName;
    dropOffLocation.latitudePosition = 10.3362;
    dropOffLocation.longitudePosition = 37.7292;
    dropOffLocation.placeID = placeId;

    Provider.of<AppInfoClass>(context, listen: false)
        .updateDropOffLocation(dropOffLocation);

    Navigator.pop(context, "placeSelected");
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {
        fetchClickedPlaceDetails(
            widget.predictedPlaceData!.place_id.toString());
      },
      style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(0))),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.share_location,
                color: Colors.grey,
              ),
              const SizedBox(
                width: 15,
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.predictedPlaceData!.main_text.toString(),
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontSize: 16, color: Colors.black87),
                    ),
                    const SizedBox(
                      height: 3,
                    ),
                    Text(
                      widget.predictedPlaceData!.secondary_text.toString(),
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontSize: 13, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
