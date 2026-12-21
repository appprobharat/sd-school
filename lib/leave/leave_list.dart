import 'dart:convert';
import 'package:sd_school/leave/leave_apply.dart';
import 'package:flutter/material.dart';
import 'package:sd_school/api_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';

class LeaveListPage extends StatefulWidget {
  const LeaveListPage({super.key});

  @override
  State<LeaveListPage> createState() => _LeaveListPageState();
}

class _LeaveListPageState extends State<LeaveListPage> {
  List<dynamic> leaves = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();

    debugPrint("========== LEAVE LIST PAGE START ==========");
    fetchLeaves();
  }

  // ================= FETCH LEAVES =================

  Future<void> fetchLeaves() async {
    debugPrint("========== FETCH LEAVES START ==========");

    if (mounted) {
      setState(() => isLoading = true);
    }

    try {
      debugPrint("API ENDPOINT: /student/leave");

      final response = await ApiService.post(context, "/student/leave");

      debugPrint("API RESPONSE: ${response?.statusCode}");
      debugPrint("API BODY: ${response?.body}");

      if (response != null && response.statusCode == 200) {
        final data = jsonDecode(response.body);

        debugPrint("DECODED DATA TYPE: ${data.runtimeType}");

        if (data is List) {
          debugPrint("TOTAL LEAVES: ${data.length}");

          for (int i = 0; i < data.length; i++) {
            debugPrint("----- LEAVE $i -----");
            debugPrint("PURPOSE: ${data[i]["Purpose"]}");
            debugPrint("STATUS: ${data[i]["Status"]}");
            debugPrint("START DATE: ${data[i]["StartDate"]}");
            debugPrint("END DATE: ${data[i]["EndDate"]}");
            debugPrint("ATTACHMENT: ${data[i]["Attachment"]}");
          }

          if (mounted) {
            setState(() {
              leaves = data;
              isLoading = false;
            });
          }
        } else {
          debugPrint("❌ API DATA IS NOT A LIST");

          if (mounted) {
            setState(() {
              leaves = [];
              isLoading = false;
            });
          }
        }
      } else {
        debugPrint("❌ FAILED TO LOAD LEAVE LIST");
        debugPrint("STATUS CODE: ${response?.statusCode}");

        if (mounted) {
          setState(() => isLoading = false);
        }
      }
    } catch (e, stackTrace) {
      debugPrint("❌ FETCH LEAVES ERROR: $e");
      debugPrint("STACK TRACE: $stackTrace");

      if (mounted) {
        setState(() => isLoading = false);
      }
    }

    debugPrint("========== FETCH LEAVES END ==========");
  }

  // ================= STATUS COLOR =================

  Color getStatusColor(dynamic status) {
    final text = getStatusText(status);

    switch (text.toLowerCase()) {
      case "approved":
        return Colors.green;
      case "pending":
        return Colors.orange;
      case "rejected":
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // ================= STATUS TEXT =================

  String getStatusText(dynamic status) {
    if (status == 1 || status == "1") return "Approved";
    if (status == 0 || status == "0") return "Pending";

    final s = status.toString().toLowerCase();

    if (s == "approved") return "Approved";
    if (s == "rejected") return "Rejected";
    if (s == "pending") return "Pending";

    return "Pending";
  }

  // ================= VIEW ATTACHMENT =================

  Future<void> openAttachment(String url) async {
    debugPrint("========== VIEW ATTACHMENT START ==========");
    debugPrint("RAW ATTACHMENT URL: $url");

    try {
      final uri = Uri.parse(url);

      debugPrint("PARSED URI: $uri");
      debugPrint("URI SCHEME: ${uri.scheme}");
      debugPrint("URI HOST: ${uri.host}");
      debugPrint("URI PATH: ${uri.path}");
      debugPrint("URI VALID: ${uri.hasAuthority}");

      if (url.trim().isEmpty) {
        debugPrint("❌ ATTACHMENT URL IS EMPTY");
        return;
      }

      debugPrint("LAUNCHING EXTERNAL APPLICATION...");

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      debugPrint("LAUNCH RESULT: $launched");

      if (!launched) {
        debugPrint("❌ CANNOT OPEN ATTACHMENT");

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Unable to open attachment")),
          );
        }
      } else {
        debugPrint("✅ ATTACHMENT OPENED SUCCESSFULLY");
      }
    } catch (e, stackTrace) {
      debugPrint("❌ ATTACHMENT OPEN ERROR: $e");
      debugPrint("STACK TRACE: $stackTrace");
    }

    debugPrint("========== VIEW ATTACHMENT END ==========");
  }

  // ================= DOWNLOAD CLICK =================

  Future<void> downloadAttachment(String url, dynamic leaveId) async {
    debugPrint("========== DOWNLOAD START ==========");
    debugPrint("LEAVE ID: $leaveId");
    debugPrint("URL: $url");

    try {
      debugPrint("STEP 1: REQUESTING FILE");

      final response = await http.get(Uri.parse(url));

      debugPrint("HTTP STATUS: ${response.statusCode}");
      debugPrint("CONTENT TYPE: ${response.headers['content-type']}");
      debugPrint("FILE SIZE: ${response.bodyBytes.length}");

      if (response.statusCode != 200) {
        debugPrint("❌ DOWNLOAD FAILED: ${response.statusCode}");

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Download failed: ${response.statusCode}")),
          );
        }
        return;
      }

      if (response.bodyBytes.isEmpty) {
        debugPrint("❌ EMPTY FILE");
        return;
      }

      debugPrint("STEP 2: GETTING DOWNLOAD DIRECTORY");

      Directory? directory;

      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      final filePath = '${directory.path}/Leave_$leaveId.jpg';

      debugPrint("FILE PATH: $filePath");

      debugPrint("STEP 3: WRITING FILE");

      final file = File(filePath);

      await file.writeAsBytes(response.bodyBytes, flush: true);

      debugPrint("FILE EXISTS: ${await file.exists()}");
      debugPrint("SAVED SIZE: ${await file.length()}");
      debugPrint("✅ DOWNLOAD SUCCESSFUL");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("File downloaded successfully"),
            action: SnackBarAction(
              label: "OPEN",
              onPressed: () async {
                await OpenFile.open(filePath);
              },
            ),
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint("❌ DOWNLOAD ERROR: $e");
      debugPrint("STACK TRACE: $stackTrace");

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Download error: $e")));
      }
    }

    debugPrint("========== DOWNLOAD END ==========");
  }
  // ================= LEAVE CARD =================

  Widget buildLeaveCard(Map<String, dynamic> leave) {
    final statusText = getStatusText(leave["Status"]);

    final attachment = leave["Attachment"]?.toString().trim() ?? "";

    debugPrint("BUILD CARD: ${leave["Purpose"]}");
    debugPrint("CARD ATTACHMENT: $attachment");

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Purpose
            Text(
              leave["Purpose"]?.toString() ?? "",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 6),

            // Start Date, End Date, Attachments
            Row(
              children: [
                const Icon(Icons.calendar_month, size: 14),
                const SizedBox(width: 4),

                Flexible(
                  child: Text(
                    leave["StartDate"]?.toString() ?? "",
                    style: const TextStyle(fontSize: 12),
                  ),
                ),

                const SizedBox(width: 6),
                const Icon(Icons.arrow_forward, size: 14),
                const SizedBox(width: 6),

                Flexible(
                  child: Text(
                    leave["EndDate"]?.toString() ?? "",
                    style: const TextStyle(fontSize: 12),
                  ),
                ),

                const Spacer(),

                // View & Download Icons
                if (attachment.isNotEmpty) ...[
                  InkWell(
                    onTap: () {
                      debugPrint("👁 VIEW ICON CLICKED");
                      debugPrint("VIEW FILE: $attachment");

                      openAttachment(attachment);
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(5),
                      child: Icon(
                        Icons.visibility_outlined,
                        size: 20,
                        color: Colors.blue,
                      ),
                    ),
                  ),

                  const SizedBox(width: 5),

                  InkWell(
                    onTap: () {
                      debugPrint("⬇ DOWNLOAD CLICKED");

                      downloadAttachment(attachment, leave["id"]);
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(5),
                      child: Icon(
                        Icons.download_outlined,
                        size: 20,
                        color: Colors.green,
                      ),
                    ),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 6),

            // Days, Applied Date, Status
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.timelapse, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        "${leave["LeaveDays"] ?? 0} days",
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.edit_calendar, size: 14),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          leave["ApplyDate"]?.toString() ?? "",
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: getStatusColor(statusText).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: getStatusColor(statusText),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ================= BUILD =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Leaves'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),

      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      floatingActionButton: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10, right: 4),
          child: FloatingActionButton.extended(
            backgroundColor: AppColors.primary,
            icon: const Icon(Icons.add),
            label: const Text("Apply"),
            onPressed: () async {
              debugPrint("========== APPLY LEAVE CLICKED ==========");

              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ApplyLeavePage()),
              );

              debugPrint("APPLY LEAVE RESULT: $result");

              if (result == true) {
                debugPrint("REFRESHING LEAVE LIST...");
                fetchLeaves();
              }
            },
          ),
        ),
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : leaves.isEmpty
          ? const Center(child: Text("No leave records found"))
          : RefreshIndicator(
              onRefresh: fetchLeaves,
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 80),
                itemCount: leaves.length,
                itemBuilder: (context, index) {
                  return buildLeaveCard(
                    Map<String, dynamic>.from(leaves[index]),
                  );
                },
              ),
            ),
    );
  }
}
