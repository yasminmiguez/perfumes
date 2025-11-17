import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const PerfumesApp());
}

class PerfumesApp extends StatelessWidget {
  const PerfumesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meus Perfumes',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const RmEntryScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

/// --------------------- Model ---------------------
class Perfume {
  final String id;
  final String rm;
  final String imagem;
  final String nome;
  final String ml;

  Perfume({
    required this.id,
    required this.rm,
    required this.imagem,
    required this.nome,
    required this.ml,
  });

  //transformar JSON em objeto
  factory Perfume.fromJson(Map<String, dynamic> json) {
    // cobre tanto `id` quanto `_id`
    return Perfume(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      rm: json['rm']?.toString() ?? '',
      imagem: json['imagem']?.toString() ?? '',
      nome: json['nome']?.toString() ?? '',
      ml: json['ml']?.toString() ?? '',
    );
  }
  //transformar objeto em JSON
  //pega o objeto Perfume e transforma em um Map (pronto para virar JSON e ser enviado à API)
  Map<String, dynamic> toJson() {
    return {'rm': rm, 'imagem': imagem, 'nome': nome, 'ml': ml};
  }
}

/// --------------------- RM Entry Screen ---------------------
class RmEntryScreen extends StatefulWidget {
  const RmEntryScreen({super.key});

  @override
  State<RmEntryScreen> createState() => _RmEntryScreenState();
}

class _RmEntryScreenState extends State<RmEntryScreen> {
  final TextEditingController _rmController = TextEditingController();
  bool _loading = true;

  //Chama a função _loadSavedRm()
  @override
  void initState() {
    super.initState();
    _loadSavedRm();
  }

  //Carrega o RM quando pesquisamos
  Future<void> _loadSavedRm() async {
    setState(() => _loading = true);
    final sp = await SharedPreferences.getInstance();
    final saved = sp.getString('rm') ?? '';
    _rmController.text = saved;
    setState(() => _loading = false);
  }

  // salva o rm informado e vai para a tela que mostra os perfumes
  Future<void> _saveAndContinue() async {
    final rm = _rmController.text.trim();
    if (rm.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Por favor, informe o RM')));
      return;
    }
    final sp = await SharedPreferences.getInstance();
    await sp.setString('rm', rm);

    // navegar para a lista, passando o rm como parâmetro
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => PerfumeListScreen(rm: rm)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Informe seu RM'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _rmController,
                    keyboardType: TextInputType.text,
                    decoration: const InputDecoration(
                      labelText: 'RM',
                      border: OutlineInputBorder(),
                      hintText: 'Ex: 123456',
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _saveAndContinue,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Continuar'),
                  ),
                ],
              ),
            ),
    );
  }
}

/// --------------------- Perfume List Screen ---------------------
class PerfumeListScreen extends StatefulWidget {
  final String rm;
  const PerfumeListScreen({super.key, required this.rm});

  @override
  State<PerfumeListScreen> createState() => _PerfumeListScreenState();
}

class _PerfumeListScreenState extends State<PerfumeListScreen> {
  static const String baseUrl =
      'https://generic-items-api-a785ff596d21.herokuapp.com';
  List<Perfume> perfumes = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    fetchPerfumes();
  }

  Future<void> fetchPerfumes() async {
    setState(() => isLoading = true);
    try {
      final url = Uri.parse('$baseUrl/api/meusperfumes/${widget.rm}');
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body is List) {
          perfumes = body.map((e) => Perfume.fromJson(e)).toList();
        } else {
          perfumes = [];
        }
      } else {
        perfumes = [];
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao buscar: ${res.statusCode}')),
        );
      }
    } catch (e) {
      perfumes = [];
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro de rede: $e')));
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> deletePerfume(String id) async {
    setState(() => isLoading = true);
    try {
      final url = Uri.parse('$baseUrl/api/meusperfumes/${widget.rm}/$id');
      final res = await http.delete(url);
      if (res.statusCode == 200) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Excluído com sucesso')));
        await fetchPerfumes();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao excluir: ${res.statusCode}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro de rede: $e')));
    } finally {
      setState(() => isLoading = false);
    }
  }

  void openAddForm() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PerfumeFormScreen(rm: widget.rm)),
    );

    // se salvou (retornou true), recarrega a lista
    if (result == true) {
      fetchPerfumes();
    }
  }

  Future<void> _changeRm() async {
    // permite mudar RM: limpa o saved RM e volta para a tela de entrada
    final sp = await SharedPreferences.getInstance();
    await sp.remove('rm');
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const RmEntryScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Meus Perfumes — RM: ${widget.rm}'),
        actions: [
          IconButton(
            tooltip: 'Mudar RM',
            onPressed: _changeRm,
            icon: const Icon(Icons.switch_account),
          ),
          IconButton(
            tooltip: 'Atualizar',
            onPressed: fetchPerfumes,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: openAddForm,
        child: const Icon(Icons.add),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : perfumes.isEmpty
          ? const Center(child: Text('Nenhum perfume cadastrado para este RM'))
          : RefreshIndicator(
              onRefresh: fetchPerfumes,
              child: ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: perfumes.length,
                itemBuilder: (context, i) {
                  final p = perfumes[i];
                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      leading: SizedBox(
                        width: 64,
                        height: 64,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: p.imagem.isNotEmpty
                              ? Image.network(
                                  p.imagem,
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, s) =>
                                      const Icon(Icons.broken_image),
                                  loadingBuilder: (c, w, chunk) {
                                    if (chunk == null) return w!;
                                    return const Center(
                                      child: CircularProgressIndicator(),
                                    );
                                  },
                                )
                              : const Icon(Icons.image_not_supported, size: 40),
                        ),
                      ),
                      title: Text(
                        p.nome,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text('ml: ${p.ml}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('Confirmar exclusão'),
                              content: Text('Excluir "${p.nome}" ?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancelar'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Excluir'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await deletePerfume(p.id);
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

/// --------------------- Perfume Form Screen ---------------------
class PerfumeFormScreen extends StatefulWidget {
  final String rm;
  const PerfumeFormScreen({super.key, required this.rm});

  @override
  State<PerfumeFormScreen> createState() => _PerfumeFormScreenState();
}

class _PerfumeFormScreenState extends State<PerfumeFormScreen> {
  static const String baseUrl =
      'https://generic-items-api-a785ff596d21.herokuapp.com';
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _imagemController = TextEditingController();
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _mlController = TextEditingController();
  bool _saving = false;
  String _imagePreviewUrl = '';

  @override
  void initState() {
    super.initState();
    _imagemController.addListener(_onImageChanged);
  }

  void _onImageChanged() {
    setState(() {
      _imagePreviewUrl = _imagemController.text.trim();
    });
  }

  Future<void> _savePerfume() async {
    if (!_formKey.currentState!.validate()) return;

    final perfume = Perfume(
      id: '',
      rm: widget.rm,
      imagem: _imagemController.text.trim(),
      nome: _nomeController.text.trim(),
      ml: _mlController.text.trim(),
    );

    setState(() => _saving = true);
    try {
      final url = Uri.parse('$baseUrl/api/meusperfumes');
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(perfume.toJson()),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfume salvo com sucesso')),
        );
        Navigator.of(context).pop(true); // retorna true indicando que salvou
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar: ${res.statusCode}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro de rede: $e')));
    } finally {
      setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _imagemController.removeListener(_onImageChanged);
    _imagemController.dispose();
    _nomeController.dispose();
    _mlController.dispose();
    super.dispose();
  }

  Widget _imagePreviewWidget() {
    final url = _imagePreviewUrl;
    if (url.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12.0),
      child: SizedBox(
        height: 180,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            url,
            fit: BoxFit.cover,
            width: double.infinity,
            errorBuilder: (c, e, s) => Container(
              color: Colors.grey[200],
              child: const Center(child: Icon(Icons.broken_image, size: 48)),
            ),
            loadingBuilder: (c, w, chunk) {
              if (chunk == null) return w!;
              return const Center(child: CircularProgressIndicator());
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Novo Perfume')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Mostrar RM no topo (carregado do shared prefs e passado via parâmetro)
            Row(
              children: [
                const Icon(Icons.badge, size: 20),
                const SizedBox(width: 8),
                Text(
                  'RM: ${widget.rm}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _imagemController,
                    decoration: const InputDecoration(
                      labelText: 'URL da imagem (imagem)',
                      border: OutlineInputBorder(),
                      hintText: 'https://...jpg',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty)
                        return 'Imagem é obrigatória';
                      if (!v.trim().startsWith('http'))
                        return 'Informe uma URL válida';
                      return null;
                    },
                  ),
                  // preview
                  _imagePreviewWidget(),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nomeController,
                    decoration: const InputDecoration(
                      labelText: 'Nome',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nome é obrigatório'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _mlController,
                    decoration: const InputDecoration(
                      labelText: 'ml',
                      border: OutlineInputBorder(),
                      hintText: 'Ex: 50',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'ml é obrigatório';
                      }

                      final value = int.tryParse(v.trim());
                      if (value == null) {
                        return 'Informe um valor numérico válido';
                      }

                      if (value < 1 || value > 1000) {
                        return 'O ml deve estar entre 1 e 1000';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save),
                      label: Text(_saving ? 'Salvando...' : 'Salvar'),
                      onPressed: _saving ? null : _savePerfume,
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
