import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../models/user_model.dart';
import 'add_user_screen.dart'; // We can reuse or create EditUserScreen

class UserListScreen extends StatelessWidget {
  final String roleFilter; // 'all', 'student', 'teacher', etc.

  const UserListScreen({Key? key, this.roleFilter = 'all'}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    
    Stream<List<UserModel>> stream;
    if (roleFilter == 'student') {
      stream = userProvider.studentsStream;
    } else if (roleFilter == 'teacher') {
      stream = userProvider.teachersStream;
    } else {
      stream = userProvider.allUsersStream;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('${roleFilter[0].toUpperCase()}${roleFilter.substring(1)} Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AddUserScreen()));
            },
          ),
        ],
      ),
      body: StreamBuilder<List<UserModel>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
             return Center(child: Text('Error: ${snapshot.error}'));
          }

          final users = snapshot.data ?? [];

          if (users.isEmpty) {
            return const Center(child: Text('No users found.'));
          }

          return ListView.builder(
            itemCount: users.length,
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final user = users[index];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text(user.fullName[0].toUpperCase())),
                  title: Text(user.fullName),
                  subtitle: Text('${user.email}\nRole: ${user.role}'),
                  isThreeLine: true,
                  trailing: PopupMenuButton(
                    onSelected: (value) async {
                       if (value == 'edit') {
                           Navigator.push(
                             context, 
                             MaterialPageRoute(builder: (_) => AddUserScreen(user: user))
                           );
                       }
                       if (value == 'delete') {
                           final confirm = await showDialog<bool>(
                             context: context,
                             builder: (context) => AlertDialog(
                               title: const Text('Confirm Delete'),
                               content: const Text('Are you sure you want to delete this user? This action cannot be undone.'),
                               actions: [
                                 TextButton(onPressed: ()=>Navigator.pop(context, false), child: const Text('Cancel')),
                                 TextButton(onPressed: ()=>Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                               ],
                             ),
                           );
                           
                           if (confirm == true) {
                             await Provider.of<UserProvider>(context, listen: false).deleteUser(user.uid);
                           }
                       }
                       // TODO: Implement Edit
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
