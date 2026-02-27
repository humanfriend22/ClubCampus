process.env.FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099";
process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8080";

import admin from 'firebase-admin';
import * as fs from 'node:fs';
import * as path from 'node:path';
import * as cliProgress from 'cli-progress';

admin.initializeApp({ projectId: 'clubcampus' });

const db = admin.firestore();
const auth = admin.auth();

// --- CONFIGURATION ---
const EXTRA_ADMIN = {
    email: "humanfriend22@gmail.com",
    password: "password",
    name: "Super Admin"
};

async function seedDatabase() {
    console.log('🌱 Starting Seed Process (Auth + Firestore)...');

    const jsonPath = path.join(import.meta.dirname, 'clubs.json');
    const clubsData: any[] = JSON.parse(fs.readFileSync(jsonPath, 'utf-8'));

    try {
        const presidentNameMap = new Map<string, string>();
        const adminUIDs: string[] = [];

        // 1. Create the Extra Admin User
        console.log('1️⃣  Creating Admin User...');
        const adminRecord = await auth.createUser({
            email: EXTRA_ADMIN.email,
            password: EXTRA_ADMIN.password,
            displayName: EXTRA_ADMIN.name
        });
        adminUIDs.push(adminRecord.uid);
        await db.collection('users').doc(adminRecord.uid).set({
            name: EXTRA_ADMIN.name,
            email: EXTRA_ADMIN.email,
            favorites: []
        });

        // 2. Create Presidents in Auth & Firestore
        console.log('2️⃣  Creating President Accounts...');
        const uniquePresidents = Array.from(new Set(clubsData.flatMap(c => c.presidents)));

        for (const name of uniquePresidents) {
            const email = `${name.toLowerCase().replace(/\s+/g, '.')}@example.com`;

            // Create Auth User
            const userRecord = await auth.createUser({
                email,
                password: 'password123',
                displayName: name
            });

            // Create Firestore Doc using SAME UID
            await db.collection('users').doc(userRecord.uid).set({
                name,
                email,
                favorites: []
            });

            presidentNameMap.set(name, userRecord.uid);
        }

        // 3. Create Clubs
        console.log('3️⃣  Creating Clubs...');
        let clubRegistryMap: { [id: string]: string } = {};
        for (let i = 0; i < clubsData.length; i++) {
            const club = clubsData[i];
            const { id, ...clubData } = club;
            const presidentUIDs = club.presidents.map((name: string) => presidentNameMap.get(name));

            const ref = await db.collection('clubs').add({
                ...clubData,
                presidents: i < 1 ? adminUIDs : presidentUIDs,
                members: [],
                singularMeetings: [{
                    title: 'Singular Meeting Example',
                    date: admin.firestore.Timestamp.fromDate(new Date()),
                    location: 'L-111',
                }],
                advisorName: 'Example Advisor',
                advisorEmail: 'advisor@mydusd.org',
                description: 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.',
            });
            clubRegistryMap[ref.id] = clubData.name;
        }

        // 4. Create Status Document
        console.log('4️⃣  Updating Status Document...');
        await db.collection('users').doc(adminRecord.uid).set({
            name: EXTRA_ADMIN.name,
            email: EXTRA_ADMIN.email,
            favorites: [Object.entries(clubRegistryMap).at(0)?.at(0)]
        });
        await db.collection('app').doc('status').set({
            admins: [],
            clubs: clubRegistryMap,
        });

        console.log('🎉 Seeding Complete!');
        console.log(`Log in as admin: ${EXTRA_ADMIN.email} / ${EXTRA_ADMIN.password}`);

    } catch (error) {
        console.error('❌ Error seeding:', error);
    }
}

seedDatabase();