import 'package:flutter/material.dart';

class HomeFooter extends StatelessWidget {
	final int currentIndex;
	final Function(int) onTabTapped;

	const HomeFooter({
		super.key,
		required this.currentIndex,
		required this.onTabTapped,
	});

	@override
	Widget build(BuildContext context) {
		final Color containerColor = const Color(0xFF2A3357); // lighter than 0xFF232F54
		final Color borderColor = Colors.white.withValues(alpha: 0.12);
		return SafeArea(
			child: Padding(
				padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
				child: Container(
					decoration: BoxDecoration(
						color: containerColor,
						borderRadius: BorderRadius.circular(22),
						border: Border.all(color: borderColor, width: 1),
						boxShadow: const [
							BoxShadow(
								color: Colors.black26,
								blurRadius: 8,
								offset: Offset(0, 2),
							),
						],
					),
					child: ClipRRect(
						borderRadius: BorderRadius.circular(22),
						child: BottomNavigationBar(
							type: BottomNavigationBarType.fixed,
							backgroundColor: Colors.transparent,
							elevation: 0,
							selectedItemColor: Colors.white,
							unselectedItemColor: Colors.white70,
							selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
							unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w400),
							currentIndex: currentIndex,
							onTap: onTabTapped,
							items: const [
								BottomNavigationBarItem(
									icon: Icon(Icons.home),
									label: 'Home',
								),
								BottomNavigationBarItem(
									icon: Icon(Icons.history),
									label: 'Orders',
								),
								BottomNavigationBarItem(
									icon: Icon(Icons.chat_bubble_outline),
									label: 'Chat',
								),
								BottomNavigationBarItem(
									icon: Icon(Icons.card_giftcard),
									label: 'Voucher',
								),
								BottomNavigationBarItem(
									icon: Icon(Icons.person),
									label: 'Profile',
								),
							],
						),
					),
				),
			),
		);
	}
} 