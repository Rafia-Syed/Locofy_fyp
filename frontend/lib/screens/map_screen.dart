import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final TextEditingController _searchController = TextEditingController();
  final LatLng _initialLocation = const LatLng(24.860966, 67.0011);
  LatLng _markerPosition = const LatLng(24.860966, 67.0011);
  GoogleMapController? _mapController;
  List<String> _filteredLocations = [];
  bool _showSuggestions = false;
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _initializeMarker();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  void _initializeMarker() {
    setState(() {
      _markers = {
        Marker(
          markerId: const MarkerId('location_marker'),
          position: _markerPosition,
          infoWindow: const InfoWindow(title: 'Selected Location'),
        ),
      };
    });
  }

  void _updateMarker(LatLng position, String? title) {
    setState(() {
      _markerPosition = position;
      _markers = {
        Marker(
          markerId: const MarkerId('location_marker'),
          position: position,
          infoWindow: InfoWindow(title: title ?? 'Selected Location'),
          draggable: true,
          onDragEnd: (LatLng newPosition) {
            setState(() {
              _markerPosition = newPosition;
            });
          },
        ),
      };
    });
  }

  void _onSearchChanged(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredLocations = [];
        _showSuggestions = false;
      } else {
        _filteredLocations = KarachiAreas.areas
            .where((area) => area.toLowerCase().contains(query.toLowerCase()))
            .toList();
        _showSuggestions = true;
      }
    });
  }

  void _selectLocation(String location) {
    setState(() {
      _searchController.text = location;
      _showSuggestions = false;
    });

    // Get coordinates for the selected location
    final coordinates = KarachiAreas.getCoordinates(location);
    if (coordinates != null) {
      _updateMarker(coordinates, location);
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(coordinates, 14),
      );
    }

    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final poppins = GoogleFonts.poppins();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        shadowColor: Colors.black12,
        centerTitle: true,
        foregroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Select Location",
          style: poppins.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.black,
          ),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            // Map with marker
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _initialLocation,
                zoom: 12,
              ),
              onMapCreated: (GoogleMapController controller) {
                _mapController = controller;
              },
              markers: _markers,
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
              mapToolbarEnabled: false,
              scrollGesturesEnabled: true,
              zoomGesturesEnabled: false,
              tiltGesturesEnabled: false,
              rotateGesturesEnabled: false,
            ),

            // Search section
            Positioned(
              top: 10,
              left: 14,
              right: 14,
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      onTap: () {
                        setState(() {
                          if (_searchController.text.isEmpty) {
                            _filteredLocations = KarachiAreas.areas;
                            _showSuggestions = true;
                          }
                        });
                      },
                      style: poppins.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: "Search location in Karachi...",
                        hintStyle: poppins.copyWith(
                          fontSize: 14,
                          color: Colors.grey.shade500,
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Colors.grey,
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 20),
                                onPressed: () {
                                  setState(() {
                                    _searchController.clear();
                                    _showSuggestions = false;
                                    _filteredLocations = [];
                                  });
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),

                  // Suggestions dropdown
                  if (_showSuggestions && _filteredLocations.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: ListView.builder(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _filteredLocations.length,
                        itemBuilder: (context, index) {
                          final location = _filteredLocations[index];
                          return ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 20,
                            ),
                            title: Text(
                              location,
                              style: poppins.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            onTap: () => _selectLocation(location),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Static list of Karachi areas with coordinates
class KarachiAreas {
  static const List<String> areas = [
    "Clifton",
    "Defence (DHA)",
    "Saddar",
    "Gulshan-e-Iqbal",
    "North Nazimabad",
    "Gulistan-e-Johar",
    "Malir",
    "Korangi",
    "Landhi",
    "Orangi Town",
    "Kemari",
    "Lyari",
    "Tariq Road",
    "Bahadurabad",
    "Nazimabad",
    "Federal B Area",
    "Gulberg",
    "Johar",
    "Shah Faisal Colony",
    "PECHS",
    "Karachi University",
    "Liaquatabad",
    "New Karachi",
    "North Karachi",
    "Surjani Town",
    "Baldia Town",
    "SITE Area",
    "Clifton Block 2",
    "Clifton Block 4",
    "Clifton Block 5",
    "DHA Phase 1",
    "DHA Phase 2",
    "DHA Phase 4",
    "DHA Phase 5",
    "DHA Phase 6",
    "DHA Phase 7",
    "DHA Phase 8",
    "Zamzama",
    "Bukhari Commercial",
    "Khadda Market",
    "Boat Basin",
    "Sea View",
    "Hawksbay",
    "Sandspit Beach",
    "Empress Market",
    "Jinnah International Airport",
    "Port Grand",
    "Dolmen Mall Clifton",
    "Lucky One Mall",
    "Emaar Crescent Bay",
    "Bahria Town Karachi",
    "Scheme 33",
    "Gulshan-e-Maymar",
    "Maymar",
    "KDA Scheme",
    "Buffer Zone",
    "Tipu Sultan Road",
    "Shahrah-e-Faisal",
    "Shahrah-e-Pakistan",
    "University Road",
    "Jail Chowrangi",
    "Nagan Chowrangi",
    "Azizabad",
    "Karimabad",
    "Water Pump",
    "Ayesha Manzil",
    "Soldier Bazaar",
    "Garden East",
    "Garden West",
    "Jamshed Town",
    "Karsaz",
    "Drigh Road",
    "Malir Cantt",
    "Quaidabad",
    "Model Colony",
    "Hussainabad",
    "Pak Colony",
    "Akhtar Colony",
    "Jauhar Chowrangi",
    "Safora Goth",
    "Sohrab Goth",
    "Shahra-e-Noorjahan",
    "Teen Talwar",
    "Do Talwar",
    "Quaid-e-Azam Mazar",
    "National Stadium Road",
    "Stadium Road",
    "Rashid Minhas Road",
    "Abul Hasan Isphani Road",
    "Nursery",
    "Shaheed-e-Millat Road",
    "Khayaban-e-Shamsheer",
    "Khayaban-e-Shahbaz",
    "Khayaban-e-Nishat",
    "Khayaban-e-Ittehad",
    "Khayaban-e-Bukhari",
    "Khayaban-e-Rahat",
    "Khayaban-e-Mujahid",
    "Khayaban-e-Jami",
    "Khayaban-e-Seher",
  ];

  // Map of locations to coordinates
  static final Map<String, LatLng> _coordinates = {
    "Clifton": const LatLng(24.8105, 67.0312),
    "Defence (DHA)": const LatLng(24.8269, 67.0753),
    "Saddar": const LatLng(24.8536, 67.0297),
    "Gulshan-e-Iqbal": const LatLng(24.9220, 67.0820),
    "North Nazimabad": const LatLng(24.9280, 67.0340),
    "Gulistan-e-Johar": const LatLng(24.9170, 67.1300),
    "Malir": const LatLng(24.8941, 67.2097),
    "Korangi": const LatLng(24.8338, 67.1223),
    "Landhi": const LatLng(24.8514, 67.2165),
    "Orangi Town": const LatLng(24.9490, 66.9950),
    "Kemari": const LatLng(24.8181, 66.9879),
    "Lyari": const LatLng(24.8697, 66.9983),
    "Tariq Road": const LatLng(24.8703, 67.0600),
    "Bahadurabad": const LatLng(24.8840, 67.0680),
    "Nazimabad": const LatLng(24.9190, 67.0350),
    "Federal B Area": const LatLng(24.8990, 67.0640),
    "Gulberg": const LatLng(24.9180, 67.0900),
    "Johar": const LatLng(24.9100, 67.1200),
    "Shah Faisal Colony": const LatLng(24.8890, 67.1650),
    "PECHS": const LatLng(24.8700, 67.0680),
    "Karachi University": const LatLng(24.9450, 67.1150),
    "Liaquatabad": const LatLng(24.9050, 67.0450),
    "New Karachi": const LatLng(24.9360, 67.0430),
    "North Karachi": const LatLng(24.9780, 67.0610),
    "Surjani Town": const LatLng(25.0210, 67.0340),
    "Baldia Town": const LatLng(24.9340, 66.9890),
    "SITE Area": const LatLng(24.8940, 67.0080),
    "DHA Phase 1": const LatLng(24.8350, 67.0650),
    "DHA Phase 2": const LatLng(24.8280, 67.0710),
    "DHA Phase 4": const LatLng(24.8190, 67.0580),
    "DHA Phase 5": const LatLng(24.8120, 67.0620),
    "DHA Phase 6": const LatLng(24.7990, 67.0540),
    "DHA Phase 7": const LatLng(24.7880, 67.0620),
    "DHA Phase 8": const LatLng(24.7770, 67.0580),
    "Zamzama": const LatLng(24.8150, 67.0310),
    "Boat Basin": const LatLng(24.8078, 67.0324),
    "Sea View": const LatLng(24.7964, 67.0201),
    "Hawksbay": const LatLng(24.8450, 66.8810),
    "Empress Market": const LatLng(24.8564, 67.0244),
    "Jinnah International Airport": const LatLng(24.9065, 67.1611),
    "Port Grand": const LatLng(24.8181, 66.9879),
    "Dolmen Mall Clifton": const LatLng(24.8105, 67.0312),
    "Lucky One Mall": const LatLng(24.8780, 67.0630),
    "Bahria Town Karachi": const LatLng(24.8590, 67.2320),
    "Quaid-e-Azam Mazar": const LatLng(24.8746, 67.0410),
    "National Stadium Road": const LatLng(24.8972, 67.0817),
  };

  static LatLng? getCoordinates(String location) {
    return _coordinates[location];
  }
}
