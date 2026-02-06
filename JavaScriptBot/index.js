require('dotenv').config();
const { Client, GatewayIntentBits, Events } = require('discord.js');
const axios = require('axios');
const { exec } = require('child_process');
const util = require('util');
const execPromise = util.promisify(exec);

// --- CONFIGURATION ---
const POLL_DELAY = 1000; // ms
const LUA_PLUGIN_URL = 'http://localhost:3060/messages';
const DISCORD_TOKEN = process.env.DISCORD_TOKEN;
const CHANNEL_ID = process.env.CHANNEL_ID;
const CONTAINER_NAME = process.env.CONTAINER_NAME || 'kyber-server';

// --- STATE ---
let lastMessageId = 0;
let httpSecret = null;

async function getHttpSecret() {
    if (httpSecret) return httpSecret;
    try {
        const { stdout } = await execPromise(`docker inspect --format="{{range .Config.Env}}{{println .}}{{end}}" ${CONTAINER_NAME}`);
        const envVars = stdout.split('\n');
        const secretVar = envVars.find(v => v.startsWith('HTTP_SECRET='));
        if (secretVar) {
            httpSecret = secretVar.split('=')[1].trim();
            return httpSecret;
        }
    } catch (error) {
        console.error('Failed to fetch HTTP_SECRET from container:', error.message);
    }
    return null;
}

// --- DISCORD CLIENT ---
const client = new Client({ intents: [GatewayIntentBits.Guilds] });

client.once(Events.ClientReady, c => {
    console.log(`Ready! Logged in as ${c.user.tag}`);
    startPolling();
});

async function pollMessages() {
    try {
        const secret = await getHttpSecret();
        const response = await axios.get(LUA_PLUGIN_URL, {
            headers: {
                'x-last-id': lastMessageId.toString(),
                'x-http-secret': secret || ''
            },
            timeout: 2000 // Don't hang forever if plugin is frozen
        });

        if (response.status === 200 && Array.isArray(response.data)) {
            const messages = response.data;
            if (messages.length > 0) {
                console.log(`Received ${messages.length} messages.`);
                const channel = await client.channels.fetch(CHANNEL_ID);

                if (!channel) {
                    console.error('Target channel not found!');
                    return;
                }

                for (const msg of messages) {
                    try {
                        // Construct the message content using Discord timestamp syntax
                        // Discord will render <t:UNIX:format> in each user's local timezone.
                        const ts = Number.isFinite(Number(msg.timestamp)) ? Math.floor(Number(msg.timestamp)) : Math.floor(Date.now() / 1000);
                        // Use the short time format 'T' (e.g. 16:20) — change ':T' to ':t' or ':f' if desired
                        await channel.send(`[<t:${ts}:T>] ${msg.content}`);

                        // Update last ID only after successful send (or at least attempt)
                        // to avoid skipping if send fails? 
                        // Actually, if discord fails we might want to retry sending these specific messages.
                        // But for simplicity/memory constraints, we update `lastMessageId` to the max received.
                        if (msg.id > lastMessageId) {
                            lastMessageId = msg.id;
                        }
                    } catch (sendErr) {
                        console.error('Failed to send message to Discord:', sendErr);
                    }
                }
            }
        }
    } catch (error) {
        if (error.code === 'ECONNREFUSED') {
            // Plugin likely not running, suppress spam
            // console.log('Lua plugin not reachable, retrying...');
        } else {
            console.error('Error polling messages:', error.message);
        }
    }
}

function startPolling() {
    // using recursive setTimeout to ensure we don't pile up requests if they take long
    const loop = async () => {
        await pollMessages();
        setTimeout(loop, POLL_DELAY);
    };
    loop();
}

if (!DISCORD_TOKEN) {
    console.error("Missing DISCORD_TOKEN in .env");
    process.exit(1);
}

if (!CHANNEL_ID) {
    console.error("Missing CHANNEL_ID in .env");
    process.exit(1);
}

client.login(DISCORD_TOKEN);
