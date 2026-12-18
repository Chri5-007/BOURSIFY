package com.boursify.swing;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class BoursifySwingApp extends JFrame {

    private static final String API_BASE = "http://localhost:8080/api/bourses";
    private static final String AUTH_LOGIN = "http://localhost:8080/api/auth/login";
    private final HttpClient httpClient = HttpClient.newHttpClient();

    private final JTextField searchField = new JTextField(22);
    private final JLabel sessionLabel = new JLabel("Mode visiteur (non connecté)");
    private final JButton loginButton = new JButton("Se connecter");

    private final DefaultTableModel tableModel = new DefaultTableModel(
            new String[]{"ID", "Titre", "Pays", "École", "Niveau", "Montant", "Date limite"}, 0) {
        @Override
        public boolean isCellEditable(int row, int column) {
            return false;
        }
    };
    private final JTable table = new JTable(tableModel);
    private final JTextArea detailArea = new JTextArea(8, 50);
    private final JButton applyButton = new JButton("Postuler sur le site officiel");

    private final List<String> liensOfficiels = new ArrayList<>();
    private final List<String> descriptions = new ArrayList<>();

    public BoursifySwingApp() {
        super("BOURSIFY — Bourses d'études internationales");
        setDefaultCloseOperation(EXIT_ON_CLOSE);
        setSize(1060, 680);
        try {
            setIconImage(javax.imageio.ImageIO.read(getClass().getResource("/logo.png")));
        } catch (Exception ignored) {
            // logo absent : la fenêtre garde son icône par défaut
        }
        setLocationRelativeTo(null);
        setLayout(new BorderLayout(10, 10));

        JPanel topPanel = new JPanel(new BorderLayout(10, 5));
        JPanel searchPanel = new JPanel(new FlowLayout(FlowLayout.LEFT));
        searchPanel.add(new JLabel("Rechercher :"));
        searchPanel.add(searchField);
        JButton searchButton = new JButton("Filtrer");
        searchButton.addActionListener(e -> chargerBourses(searchField.getText()));
        searchPanel.add(searchButton);
        topPanel.add(searchPanel, BorderLayout.WEST);

        JPanel authPanel = new JPanel(new FlowLayout(FlowLayout.RIGHT));
        sessionLabel.setFont(sessionLabel.getFont().deriveFont(Font.BOLD));
        authPanel.add(sessionLabel);
        loginButton.addActionListener(e -> ouvrirDialogueConnexion());
        authPanel.add(loginButton);
        topPanel.add(authPanel, BorderLayout.EAST);
        add(topPanel, BorderLayout.NORTH);

        table.setSelectionMode(ListSelectionModel.SINGLE_SELECTION);
        table.setRowHeight(24);
        table.getSelectionModel().addListSelectionListener(e -> {
            if (!e.getValueIsAdjusting()) {
                afficherDetails(table.getSelectedRow());
            }
        });
        add(new JScrollPane(table), BorderLayout.CENTER);

        JPanel bottomPanel = new JPanel(new BorderLayout(6, 6));
        detailArea.setEditable(false);
        detailArea.setLineWrap(true);
        detailArea.setWrapStyleWord(true);
        bottomPanel.add(new JScrollPane(detailArea), BorderLayout.CENTER);

        applyButton.setEnabled(false);
        applyButton.addActionListener(e -> ouvrirLienOfficiel());
        bottomPanel.add(applyButton, BorderLayout.SOUTH);
        add(bottomPanel, BorderLayout.SOUTH);

        chargerBourses("");
    }

    private void ouvrirDialogueConnexion() {
        JTextField emailField = new JTextField("etudiant@boursify.org", 22);
        JPasswordField passField = new JPasswordField("Etudiant2026!", 22);

        JPanel panel = new JPanel(new GridLayout(0, 1, 4, 4));
        panel.add(new JLabel("Le serveur reconnaît automatiquement votre rôle (Étudiant ou Admin) :"));
        panel.add(new JLabel("Email :"));
        panel.add(emailField);
        panel.add(new JLabel("Mot de passe :"));
        panel.add(passField);

        int res = JOptionPane.showConfirmDialog(this, panel, "Connexion Boursify", JOptionPane.OK_CANCEL_OPTION);
        if (res != JOptionPane.OK_OPTION) return;

        String jsonBody = String.format("{\"email\":\"%s\",\"motDePasse\":\"%s\"}",
                escapeJson(emailField.getText().trim()),
                escapeJson(new String(passField.getPassword())));

        HttpRequest req = HttpRequest.newBuilder()
                .uri(URI.create(AUTH_LOGIN))
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(jsonBody))
                .build();

        httpClient.sendAsync(req, HttpResponse.BodyHandlers.ofString())
                .thenAccept(response -> SwingUtilities.invokeLater(() -> {
                    if (response.statusCode() == 200) {
                        String body = response.body();
                        String role = extraireChampPlat(body, "role");
                        String prenom = extraireChampPlat(body, "prenom");
                        String nom = extraireChampPlat(body, "nom");
                        String libelle = "ADMINISTRATEUR".equals(role) ? "Administrateur" : "Étudiant";
                        sessionLabel.setText("Connecté (" + libelle + ") : " + prenom + " " + nom);
                        JOptionPane.showMessageDialog(this,
                                "Connexion réussie !\nRôle détecté par le serveur : " + libelle,
                                "Authentification", JOptionPane.INFORMATION_MESSAGE);
                    } else {
                        JOptionPane.showMessageDialog(this,
                                "Identifiants invalides (HTTP " + response.statusCode() + ").",
                                "Erreur de connexion", JOptionPane.ERROR_MESSAGE);
                    }
                }))
                .exceptionally(ex -> {
                    SwingUtilities.invokeLater(() -> JOptionPane.showMessageDialog(this,
                            "Backend injoignable sur " + AUTH_LOGIN,
                            "Erreur réseau", JOptionPane.ERROR_MESSAGE));
                    return null;
                });
    }

    private void chargerBourses(String query) {
        String url = API_BASE;
        if (query != null && !query.isBlank()) {
            url += "?q=" + URLEncoder.encode(query.trim(), StandardCharsets.UTF_8);
        }
        HttpRequest request = HttpRequest.newBuilder().uri(URI.create(url)).GET().build();
        httpClient.sendAsync(request, HttpResponse.BodyHandlers.ofString())
                .thenAccept(res -> SwingUtilities.invokeLater(() -> {
                    if (res.statusCode() == 200) {
                        remplirTable(res.body());
                    } else {
                        detailArea.setText("Erreur API : HTTP " + res.statusCode());
                    }
                }))
                .exceptionally(ex -> {
                    SwingUtilities.invokeLater(() ->
                            detailArea.setText("Impossible de joindre l'API Spring Boot (" + API_BASE + ").\n"
                                    + "Démarrez le backend puis cliquez sur Filtrer."));
                    return null;
                });
    }

    private void remplirTable(String json) {
        tableModel.setRowCount(0);
        liensOfficiels.clear();
        descriptions.clear();
        applyButton.setEnabled(false);

        for (String obj : splitTopLevelObjects(json)) {
            String id = extraireNombrePlat(obj, "id");
            String titre = extraireChampPlat(obj, "titre");
            String niveau = extraireChampPlat(obj, "niveauRequis");
            String duree = extraireChampPlat(obj, "duree");
            String langue = extraireChampPlat(obj, "langueRequise");
            String montant = extraireChampPlat(obj, "montant");
            String dateLimite = extraireChampPlat(obj, "dateLimite");
            String lien = extraireChampPlat(obj, "lienOfficiel");
            String desc = extraireChampPlat(obj, "description");
            String pays = extraireChampPlat(extraireSousObjet(obj, "paysAccueil"), "nomPays");
            String univJson = extraireSousObjet(obj, "universite");
            String univ = extraireChampPlat(univJson, "nomUniversite");
            String ville = extraireChampPlat(univJson, "ville");
            String commentaire = extraireChampPlat(univJson, "commentaire");

            tableModel.addRow(new Object[]{id, titre, pays, univ, niveau, montant, dateLimite});
            liensOfficiels.add(lien);

            StringBuilder sb = new StringBuilder();
            sb.append(desc);
            if (!univ.isBlank()) sb.append("\n\nÉcole : ").append(univ).append(ville.isBlank() ? "" : " (" + ville + ")");
            if (!commentaire.isBlank()) sb.append("\nCommentaire école : ").append(commentaire);
            if (!duree.isBlank()) sb.append("\nDurée : ").append(duree);
            if (!langue.isBlank()) sb.append(" | Langue : ").append(langue);
            descriptions.add(sb.toString());
        }

        if (tableModel.getRowCount() == 0) {
            detailArea.setText("Aucune bourse ouverte trouvée.");
        } else {
            detailArea.setText(tableModel.getRowCount() + " bourses chargées. Sélectionnez une ligne pour voir les détails.");
        }
    }

    private List<String> splitTopLevelObjects(String jsonArray) {
        List<String> list = new ArrayList<>();
        int depth = 0;
        int start = -1;
        boolean inString = false;
        for (int i = 0; i < jsonArray.length(); i++) {
            char c = jsonArray.charAt(i);
            if (c == '"' && (i == 0 || jsonArray.charAt(i - 1) != '\\')) {
                inString = !inString;
            }
            if (inString) continue;
            if (c == '{') {
                if (depth == 0) start = i;
                depth++;
            } else if (c == '}') {
                depth--;
                if (depth == 0 && start >= 0) {
                    list.add(jsonArray.substring(start, i + 1));
                    start = -1;
                }
            }
        }
        return list;
    }

    private String extraireSousObjet(String json, String key) {
        int idx = json.indexOf("\"" + key + "\":{");
        if (idx < 0) return "";
        int start = json.indexOf('{', idx);
        int depth = 0;
        boolean inString = false;
        for (int i = start; i < json.length(); i++) {
            char c = json.charAt(i);
            if (c == '"' && json.charAt(i - 1) != '\\') inString = !inString;
            if (inString) continue;
            if (c == '{') depth++;
            else if (c == '}') {
                depth--;
                if (depth == 0) return json.substring(start, i + 1);
            }
        }
        return "";
    }

    private String extraireChampPlat(String json, String champ) {
        if (json == null || json.isEmpty()) return "";
        Matcher m = Pattern.compile("\"" + Pattern.quote(champ) + "\":\"((?:\\\\.|[^\"\\\\])*)\"").matcher(json);
        if (m.find()) {
            return m.group(1).replace("\\\"", "\"").replace("\\n", "\n").replace("\\\\", "\\");
        }
        return "";
    }

    private String extraireNombrePlat(String json, String champ) {
        Matcher m = Pattern.compile("\"" + Pattern.quote(champ) + "\":(\\d+)").matcher(json);
        return m.find() ? m.group(1) : "";
    }

    private String escapeJson(String s) {
        return s.replace("\\", "\\\\").replace("\"", "\\\"");
    }

    private void afficherDetails(int row) {
        if (row < 0 || row >= descriptions.size()) {
            detailArea.setText("");
            applyButton.setEnabled(false);
            return;
        }
        detailArea.setText(descriptions.get(row));
        detailArea.setCaretPosition(0);
        String lien = liensOfficiels.get(row);
        applyButton.setEnabled(lien != null && !lien.isBlank());
    }

    private void ouvrirLienOfficiel() {
        int row = table.getSelectedRow();
        if (row < 0 || row >= liensOfficiels.size()) return;
        String lien = liensOfficiels.get(row);
        try {
            if (Desktop.isDesktopSupported()) {
                Desktop.getDesktop().browse(URI.create(lien));
            }
        } catch (Exception ex) {
            JOptionPane.showMessageDialog(this, "Lien officiel : " + lien);
        }
    }

    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> new BoursifySwingApp().setVisible(true));
    }
}
