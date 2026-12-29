import 'dart:convert';

import 'package:businessbuddy/network/all_url.dart';
import 'package:http/http.dart' as http;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

const String _autocompleteUrl =
    'https://places.googleapis.com/v1/places:autocomplete';

const String _placesBaseUrl = 'https://places.googleapis.com/v1/places';

// --------------------------------------------------
// UPDATE USER LOCATION
// --------------------------------------------------

Future<String> updateUserLocation() async {
  try {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      return '';
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return '';
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );

    final placemarks = await Geocoding().placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (placemarks.isEmpty) {
      return '';
    }

    final placemark = placemarks.first;
    // print('placemark.street=======>${placemark.street}');
    // print('placemark.subLocality=======>${placemark.subLocality}');
    // print('placemark.locality=======>${placemark.locality}');
    // print(
    //   'placemark.administrativeArea=======>${placemark.administrativeArea}',
    // );
    // print('placemark.country=======>${placemark.country}');
    // print('placemark.postalCode=======>${placemark.postalCode}');

    final addressParts = [
      placemark.street,
      // placemark.subLocality,
      placemark.locality,
      placemark.administrativeArea,
      // placemark.country,
      // placemark.postalCode,
    ].where((value) => value != null && value.trim().isNotEmpty).toList();

    return addressParts.join(', ');
  } catch (_) {
    // print('UPDATE LOCATION ERROR: $e');
    // print(stackTrace);

    return 'Pune, Maharashtra';
  }
}

// --------------------------------------------------
// GOOGLE PLACES AUTOCOMPLETE (NEW)
// --------------------------------------------------

Future<List<Map<String, dynamic>>> getPlaces(String search) async {
  if (search.trim().isEmpty) {
    return [];
  }

  try {
    // final sessionToken = _getSessionToken();

    final response = await http.post(
      Uri.parse(_autocompleteUrl),
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': googleMapsApi,
        'X-Goog-FieldMask':
            'suggestions.placePrediction.placeId,'
            'suggestions.placePrediction.text',
      },
      body: jsonEncode({
        'input': search.trim(),
        'includedRegionCodes': ['in'],
        'languageCode': 'en',
        'regionCode': 'IN',
        // 'sessionToken': sessionToken,
      }),
    );

    if (response.statusCode != 200) {
      return [];
    }

    final data = jsonDecode(response.body);

    final suggestions = data['suggestions'] as List? ?? [];

    final List<Map<String, dynamic>> results = [];

    for (final suggestion in suggestions) {
      final prediction = suggestion['placePrediction'];


      if (prediction == null) continue;

      final placeId = prediction['placeId']?.toString() ?? '';

      final description = prediction['text']?['text']?.toString() ?? '';

      if (placeId.isEmpty || description.isEmpty) {
        continue;
      }

      results.add({
        'place_id': placeId,
        'description': description,
        'country': '',
        'state': '',
        'city': '',
        'area': '',
        'lat': '',
        'lng': '',
      });
    }

    return results;
  } catch (_) {
    return [];
  }
}

// --------------------------------------------------
// GOOGLE PLACE DETAILS (NEW)
// --------------------------------------------------

Future<Map<String, String>> getPlaceDetails(String placeId) async {
  if (placeId.trim().isEmpty) {
    return {};
  }

  try {
    // final sessionToken = _placesSessionToken;

    final url = Uri.parse(
      '$_placesBaseUrl/${Uri.encodeComponent(placeId.trim())}',
    );

    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': googleMapsApi,
        'X-Goog-FieldMask': 'addressComponents,location,formattedAddress',
        // if (sessionToken != null)
        //   'X-Goog-Session-Token': sessionToken,
      },
    );

    if (response.statusCode != 200) {
      return {};
    }

    final data = jsonDecode(response.body);

    final components = data['addressComponents'] as List? ?? [];

    final location = data['location'] as Map<String, dynamic>? ?? {};

    String country = '';
    String state = '';
    String city = '';
    String area = '';

    for (final component in components) {
      final types = List<String>.from(component['types'] ?? []);

      final value = component['longText']?.toString() ?? '';

      if (types.contains('country')) {
        country = value;
      }

      if (types.contains('administrative_area_level_1')) {
        state = value;
      }

      if (types.contains('locality') ||
          (city.isEmpty && types.contains('postal_town')) ||
          (city.isEmpty && types.contains('administrative_area_level_2'))) {
        city = value;
      }

      if (types.contains('sublocality_level_1') ||
          types.contains('sublocality') ||
          types.contains('neighborhood')) {
        if (area.isEmpty) {
          area = value;
        }
      }
    }

    final result = {
      'country': country,
      'state': state,
      'city': city,
      'area': area,
      'lat': location['latitude']?.toString() ?? '',
      'lng': location['longitude']?.toString() ?? '',
      'formatted_address': data['formattedAddress']?.toString() ?? '',
    };

    // End this autocomplete session after Place Details.
    // _placesSessionToken = null;

    return result;
  } catch (_) {
    return {};
  }
}

// Future<String> updateUserLocation() async {
//   String userLocation = '';
//   LocationPermission permission = await Geolocator.requestPermission();
//   if (permission == LocationPermission.denied ||
//       permission == LocationPermission.deniedForever) {
//     return '';
//   }
//   try {
//     Position position = await Geolocator.getCurrentPosition(
//       locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
//     );
//     List<Placemark> placemarks = await Geocoding().placemarkFromCoordinates(
//       position.latitude,
//       position.longitude,
//     );
//     Placemark placemark = placemarks[0];
//     if (placemarks.isNotEmpty) {
//       userLocation =
//           '${placemark.street},${placemark.subLocality}, ${placemark.locality},${placemark.country},${placemark.postalCode}';
//     }
//     return userLocation;
//   } catch (e) {
//     print('Error getting user location: $e');
//     return 'Pune, Maharashtra';
//   }
//   return userLocation;
// }

//
// Future<String> updateUserLocation() async {
//   String userLocation = '';
//
//   try {
//     Position position = await Geolocator.getCurrentPosition(
//       locationSettings: const LocationSettings(
//         accuracy: LocationAccuracy.high,
//         distanceFilter: 0,
//       ),
//     );
//
//     List<Placemark> placemarks = await geocoding.placemarkFromCoordinates(
//       position.latitude,
//       position.longitude,
//     );
//
//     if (placemarks.isNotEmpty) {
//       print('placemarks');
//       print(placemarks);
//       final placemark = placemarks.first;
//       // return '${placemark.street}, ${placemark.locality}';
//       return "${placemark.name}, ${placemark.subLocality}, ${placemark.locality}, ${placemark.country}";
//     }
//   } catch (e) {
//     return 'Pune, Maharashtra';
//   }
//   return userLocation;
// }

// Future<List<Map<String, dynamic>>> getPlaces(String search) async {
//   try {
//     String baseURL =
//         'https://maps.googleapis.com/maps/api/place/autocomplete/json';
//     String apiKey = googleMapsApi;
//     String request = '$baseURL?input=$search&components=country:in&key=$apiKey';
//
//     var response = await http.get(Uri.parse(request));
//     print('response================>${response.body}');
//     print(response);
//     if (response.statusCode == 200) {
//       var data = jsonDecode(response.body);
//
//       List<Map<String, dynamic>> results = [];
//
//       for (var place in data['predictions']) {
//         final placeId = place['place_id'];
//         final description = place['description'];
//
//         // ✅ fetch structured details
//         final details = await getPlaceDetails(placeId);
//         results.add({
//           "place_id": placeId,
//           "description": description,
//           "country": details["country"],
//           "state": details["state"],
//           "city": details["city"],
//           "area": details["area"],
//           "lat": details["lat"],
//           "lng": details["lng"],
//         });
//       }
//
//       return results;
//     }
//     return [];
//   } catch (error) {
//     print('error=====================>$error');
//     return [];
//   }
// }
//
// // Future<List<Map<String, dynamic>>> getPlaces(String search) async {
// //   String baseURL =
// //       'https://maps.googleapis.com/maps/api/place/autocomplete/json';
// //   String apiKey = googleMapsApi;
// //   String request = '$baseURL?input=$search&key=$apiKey';
// //
// //   var response = await http.get(Uri.parse(request));
// //
// //   if (response.statusCode == 200) {
// //     var data = jsonDecode(response.body);
// //     print(data);
// //     log(data.toString(),name: 'getPlaces result');
// //     var places = List<Map<String, dynamic>>.from(data['predictions']
// //         .map((place) => {
// //               'place_id': place['place_id'],
// //               'description': place['description'],
// //             })
// //         .toList());
// //
// //     return places;
// //   }
// //   return [];
// // }
//
// // // for more attributes you can check the results of https://maps.googleapis.com/maps/api/place/details/json?place_id=ChIJ3T8F3fDhDDkRnxNgWBpc2Zc&key=AIzaSyD9CpE_30XcnsmEO-V5VcinyrEWUhpflBw
// //   Future<Map<String, dynamic>> getPlaceDetails(String placeId) async {
// //     String baseURL = 'https://maps.googleapis.com/maps/api/place/details/json';
// //     String apiKey = googleMapsApi;
// //     String request = '$baseURL?place_id=$placeId&key=$apiKey';
// //     var response = await http.get(Uri.parse(request));
// //     if (response.statusCode == 200) {
// //       var data = jsonDecode(response.body);
// //       var location = data['result']['geometry']['location'];
// //
// //       return {
// //         'lat': location['lat'],
// //         'lng': location['lng'],
// //       };
// //     }
// //     return {};
// //   }
//
// Future<Map<String, String>> getPlaceDetails(String placeId) async {
//   const apiKey = googleMapsApi;
//   final url =
//       "https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&key=$apiKey";
//
//   final response = await http.get(Uri.parse(url));
//
//   if (response.statusCode == 200) {
//     final data = jsonDecode(response.body);
//     final components = data["result"]["address_components"] as List;
//     final location = data["result"]["geometry"]["location"];
//     // print('location=========>$location');
//     String country = "";
//     String state = "";
//     String city = "";
//     String area = "";
//
//     for (var comp in components) {
//       final types = comp["types"] as List;
//
//       if (types.contains("country")) {
//         country = comp["long_name"];
//       } else if (types.contains("administrative_area_level_1")) {
//         state = comp["long_name"];
//       } else if (types.contains("locality")) {
//         city = comp["long_name"];
//       } else if (types.contains("sublocality") ||
//           types.contains("sublocality_level_1") ||
//           types.contains("neighborhood")) {
//         area = comp["long_name"];
//       }
//     }
//
//     return {
//       "country": country,
//       "state": state,
//       "city": city,
//       "area": area,
//       "lat": location["lat"].toString(),
//       "lng": location["lng"].toString(),
//     };
//   }
//
//   return {};
// }
