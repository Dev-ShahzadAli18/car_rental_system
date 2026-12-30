import 'package:flutter/material.dart';
import '../../utils/responsive.dart';
import '../../models/chat_message_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/custom_search_bar.dart';
import 'chat_screen.dart';

class InboxScreen extends StatefulWidget {
  final VoidCallback? onBackTap;

  const InboxScreen({
    super.key,
    this.onBackTap,
  });

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  final List<ChatContactModel> _contacts = List.from(mockContacts);

  void _openChat(ChatContactModel contact) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          contactName: contact.name,
          contactAvatar: contact.avatarUrl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontal = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(61),
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: Responsive.maxContentWidth),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildHeader(horizontal),
                  const Divider(color: AppColors.divider, thickness: 1, height: 1),
                ],
              ),
            ),
          ),
        ),
      ),
      body: ResponsiveContentWrapper(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: horizontal),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              const CustomSearchBar(),
              const SizedBox(height: 20),
              _buildStories(),
              const SizedBox(height: 16),
              _buildContactList(),
              SizedBox(height: Responsive.bottomNavPadding(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(double horizontal) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontal, vertical: 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: widget.onBackTap ?? () => Navigator.of(context).maybePop(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cardBorder, width: 1.2),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const CircleAvatar(
            radius: 20,
            backgroundImage: NetworkImage(
              'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=200&q=80',
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Chats',
            style: AppTextStyles.title.copyWith(fontSize: 18),
          ),
          const Spacer(),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.cardBorder, width: 1.2),
            ),
            child: const Icon(
              Icons.more_horiz_rounded,
              color: AppColors.textPrimary,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStories() {
    return SizedBox(
      height: 95,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildAddStory(),
          const SizedBox(width: 14),
          ..._contacts.map(_buildStoryItem),
        ],
      ),
    );
  }

  Widget _buildAddStory() {
    return Column(
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.cardBorder, width: 1.5),
          ),
          child: const Center(
            child: Icon(Icons.add, size: 28, color: AppColors.textPrimary),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Add story',
          style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildStoryItem(ChatContactModel contact) {
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.accentBlue, width: 2),
              image: DecorationImage(
                image: NetworkImage(contact.avatarUrl),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            contact.name.split(' ').first,
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildContactList() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _contacts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        return _buildContactTile(_contacts[index]);
      },
    );
  }

  Widget _buildContactTile(ChatContactModel contact) {
    return GestureDetector(
      onTap: () => _openChat(contact),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundImage: NetworkImage(contact.avatarUrl),
                ),
                if (contact.isOnline)
                  Positioned(
                    bottom: 0,
                    right: 2,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: AppColors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    contact.name,
                    style: AppTextStyles.titleSmall.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    contact.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(
                      color: contact.unreadCount > 0
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight: contact.unreadCount > 0
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (contact.unreadCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: const BoxDecoration(
                      color: AppColors.accentBlue,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${contact.unreadCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  contact.time,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
