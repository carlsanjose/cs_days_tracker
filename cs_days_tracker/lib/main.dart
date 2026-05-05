import 'package:flutter/material.dart';
import 'db_helper.dart';

void main() {
  runApp(const CSDaysApp());
}

class CSDaysApp extends StatelessWidget {
  const CSDaysApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CS Days 2026 - Board & Card',
      theme: ThemeData(primarySwatch: Colors.deepPurple),
      home: const ScoreBoardScreen(),
    );
  }
}

class ScoreBoardScreen extends StatefulWidget {
  const ScoreBoardScreen({super.key});

  @override
  State<ScoreBoardScreen> createState() => _ScoreBoardScreenState();
}

class _ScoreBoardScreenState extends State<ScoreBoardScreen> {
  List<Team> teams = [];
  bool isLoading = false;
  
  // Track IDs of newly added teams during this session
  Set<int> newlyAddedTeamIds = {};

  @override
  void initState() {
    super.initState();
    refreshTeams();
  }

  Future refreshTeams() async {
    setState(() => isLoading = true);
    final fetchedTeams = await DatabaseHelper.instance.readAllTeams();
    
    // FEATURE 1: Sort by total score descending
    fetchedTeams.sort((a, b) {
      int scoreA = (a.traditionalPoints * 200) + (a.boardPoints * 1500) + (a.tcgPoints * 500);
      int scoreB = (b.traditionalPoints * 200) + (b.boardPoints * 1500) + (b.tcgPoints * 500);
      return scoreB.compareTo(scoreA); // Highest score at the top
    });

    teams = fetchedTeams;
    setState(() => isLoading = false);
  }

  // Dialog to Add a New Team
  void _showAddTeamDialog() {
    TextEditingController controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add New Team'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Team Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                // Save the new ID and add it to our tracking set
                int newId = await DatabaseHelper.instance.createTeam(Team(name: controller.text));
                newlyAddedTeamIds.add(newId); 
                
                refreshTeams();
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  // Dialog to Add Points (Update)
// FEATURE 3: Manage Points Dialog (Add & Remove)
  void _showManagePointsDialog(Team team) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder( // StatefulBuilder allows the dialog to update instantly
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('Manage Wins: ${team.name}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildPointManager('Trad Card Game', '+200', team.traditionalPoints, 
                  onAdd: () async {
                    team.traditionalPoints++;
                    await DatabaseHelper.instance.updateTeam(team);
                    refreshTeams();
                    setDialogState(() {});
                  },
                  onRemove: () async {
                    if (team.traditionalPoints > 0) {
                      team.traditionalPoints--;
                      await DatabaseHelper.instance.updateTeam(team);
                      refreshTeams();
                      setDialogState(() {});
                    }
                  }
                ),
                const Divider(),
                _buildPointManager('Board Game', '+1500', team.boardPoints, 
                  onAdd: () async {
                    team.boardPoints++;
                    await DatabaseHelper.instance.updateTeam(team);
                    refreshTeams();
                    setDialogState(() {});
                  },
                  onRemove: () async {
                    if (team.boardPoints > 0) {
                      team.boardPoints--;
                      await DatabaseHelper.instance.updateTeam(team);
                      refreshTeams();
                      setDialogState(() {});
                    }
                  }
                ),
                const Divider(),
                _buildPointManager('TCG', '+500', team.tcgPoints, 
                  onAdd: () async {
                    team.tcgPoints++;
                    await DatabaseHelper.instance.updateTeam(team);
                    refreshTeams();
                    setDialogState(() {});
                  },
                  onRemove: () async {
                    if (team.tcgPoints > 0) {
                      team.tcgPoints--;
                      await DatabaseHelper.instance.updateTeam(team);
                      refreshTeams();
                      setDialogState(() {});
                    }
                  }
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              )
            ],
          );
        }
      ),
    );
  }

  // Helper widget to keep the dialog code clean
  Widget _buildPointManager(String title, String pts, int currentWins, {required VoidCallback onAdd, required VoidCallback onRemove}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(pts, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
              onPressed: onRemove,
            ),
            Text('$currentWins', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            IconButton(
              icon: const Icon(Icons.add_circle, color: Colors.green),
              onPressed: onAdd,
            ),
          ],
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CS Days 2026: Scores')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : teams.isEmpty
              ? const Center(child: Text('No teams yet. Add one!'))
              : ListView.builder(
                  itemCount: teams.length,
                  itemBuilder: (context, index) {
                    final team = teams[index];
                    return Dismissible(
                      key: Key(team.id.toString()),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (direction) async {
                        await DatabaseHelper.instance.deleteTeam(team.id!);
                        refreshTeams();
                      },
                      child: Card(
                        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: Builder(
                          builder: (context) {
                            // --- THE MATH ---
                            int tradScore = team.traditionalPoints * 200;
                            int boardScore = team.boardPoints * 1500;
                            int tcgScore = team.tcgPoints * 500;
                            int totalScore = tradScore + boardScore + tcgScore;

                            return ListTile(
                              title: Text(
                                team.name, 
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)
                              ),
                              // --- THE NEW DISPLAY ---
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Wins: Trad (${team.traditionalPoints}) | Board (${team.boardPoints}) | TCG (${team.tcgPoints})'),
                                    const SizedBox(height: 4),
                                    Text('Pts: Trad ($tradScore) | Board ($boardScore) | TCG ($tcgScore)'),
                                    const SizedBox(height: 4),
                                    Text(
                                      'TOTAL SCORE: $totalScore', 
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple)
                                    ),
                                  ],
                                ),
                              ),
                              trailing: const Icon(Icons.add_circle, color: Colors.deepPurple, size: 32),
                              onTap: () => _showManagePointsDialog(team),
                            );
                          }
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTeamDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}